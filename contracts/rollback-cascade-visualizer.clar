;; title: rollback-cascade-visualizer
;; version: 1.0.0
;; summary: Tracks cascading bug effects from production deployments
;; description: Models how fixing one bug introduces multiple new issues with escalating severity

;; Constants for error handling
(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-DEPLOYMENT-NOT-FOUND (err u101))
(define-constant ERR-INVALID-SEVERITY (err u102))
(define-constant ERR-DEPLOYMENT-EXISTS (err u103))
(define-constant ERR-INVALID-PARAMETERS (err u104))
(define-constant ERR-MAX-BUGS-REACHED (err u105))
(define-constant ERR-INVALID-TIMESTAMP (err u106))

;; Severity level constants
(define-constant SEVERITY-LOW u1)
(define-constant SEVERITY-MEDIUM u2)
(define-constant SEVERITY-HIGH u3)
(define-constant SEVERITY-CRITICAL u4)
(define-constant SEVERITY-CATASTROPHIC u5)

;; Configuration constants
(define-constant MAX-BUGS-PER-DEPLOYMENT u50)
(define-constant EMBARRASSMENT-MULTIPLIER u10)
(define-constant CASCADE-FACTOR u3)

;; Contract owner
(define-data-var contract-owner principal tx-sender)

;; Deployment counter for unique IDs
(define-data-var deployment-counter uint u0)

;; Total deployments tracked
(define-data-var total-deployments uint u0)

;; Total bugs recorded across all deployments
(define-data-var total-bugs-recorded uint u0)

;; Data map for deployment information
(define-map deployments
  { deployment-id: uint }
  {
    deployer: principal,
    deployment-time: uint,
    initial-bug-count: uint,
    current-bug-count: uint,
    total-embarrassment-score: uint,
    is-active: bool,
    rollback-count: uint,
    description: (string-ascii 256)
  }
)

;; Data map for individual bugs within deployments
(define-map deployment-bugs
  { deployment-id: uint, bug-index: uint }
  {
    severity: uint,
    embarrassment-level: uint,
    timestamp: uint,
    fixed: bool,
    introduced-bug-count: uint,
    description: (string-ascii 256)
  }
)

;; Map to track cascade relationships
(define-map bug-cascade-history
  { deployment-id: uint }
  {
    max-cascade-depth: uint,
    total-cascade-events: uint,
    last-cascade-time: uint
  }
)

;; Map for deployment statistics
(define-map deployer-stats
  { deployer: principal }
  {
    total-deployments: uint,
    total-bugs-created: uint,
    highest-embarrassment: uint,
    last-deployment-time: uint
  }
)

;; Public function: Create a new deployment
(define-public (create-deployment (description (string-ascii 256)) (initial-bugs uint))
  (let
    (
      (deployment-id (+ (var-get deployment-counter) u1))
      (current-time stacks-block-height)
    )
    ;; Validate inputs
    (asserts! (> (len description) u0) ERR-INVALID-PARAMETERS)
    (asserts! (<= initial-bugs MAX-BUGS-PER-DEPLOYMENT) ERR-INVALID-PARAMETERS)
    
    ;; Store deployment information
    (map-set deployments
      { deployment-id: deployment-id }
      {
        deployer: tx-sender,
        deployment-time: current-time,
        initial-bug-count: initial-bugs,
        current-bug-count: initial-bugs,
        total-embarrassment-score: u0,
        is-active: true,
        rollback-count: u0,
        description: description
      }
    )
    
    ;; Initialize cascade history
    (map-set bug-cascade-history
      { deployment-id: deployment-id }
      {
        max-cascade-depth: u0,
        total-cascade-events: u0,
        last-cascade-time: current-time
      }
    )
    
    ;; Update deployer statistics
    (update-deployer-stats tx-sender deployment-id current-time)
    
    ;; Update counters
    (var-set deployment-counter deployment-id)
    (var-set total-deployments (+ (var-get total-deployments) u1))
    
    (ok deployment-id)
  )
)

;; Public function: Add a bug to an existing deployment
(define-public (add-bug-to-cascade 
    (deployment-id uint) 
    (severity uint) 
    (description (string-ascii 256))
    (introduced-count uint))
  (let
    (
      (deployment (unwrap! (map-get? deployments { deployment-id: deployment-id }) ERR-DEPLOYMENT-NOT-FOUND))
      (current-bug-count (get current-bug-count deployment))
      (bug-index (+ current-bug-count u1))
      (embarrassment (calculate-embarrassment severity introduced-count))
      (current-time stacks-block-height)
    )
    ;; Validate inputs
    (asserts! (and (>= severity SEVERITY-LOW) (<= severity SEVERITY-CATASTROPHIC)) ERR-INVALID-SEVERITY)
    (asserts! (< current-bug-count MAX-BUGS-PER-DEPLOYMENT) ERR-MAX-BUGS-REACHED)
    (asserts! (get is-active deployment) ERR-DEPLOYMENT-NOT-FOUND)
    (asserts! (> (len description) u0) ERR-INVALID-PARAMETERS)
    
    ;; Add bug to deployment
    (map-set deployment-bugs
      { deployment-id: deployment-id, bug-index: bug-index }
      {
        severity: severity,
        embarrassment-level: embarrassment,
        timestamp: current-time,
        fixed: false,
        introduced-bug-count: introduced-count,
        description: description
      }
    )
    
    ;; Update deployment stats
    (map-set deployments
      { deployment-id: deployment-id }
      (merge deployment {
        current-bug-count: bug-index,
        total-embarrassment-score: (+ (get total-embarrassment-score deployment) embarrassment)
      })
    )
    
    ;; Update cascade history if new bugs were introduced
    (if (> introduced-count u0)
      (update-cascade-history deployment-id introduced-count current-time)
      true
    )
    
    ;; Update global bug counter
    (var-set total-bugs-recorded (+ (var-get total-bugs-recorded) u1))
    
    (ok bug-index)
  )
)

;; Public function: Mark a bug as fixed
(define-public (mark-bug-fixed (deployment-id uint) (bug-index uint))
  (let
    (
      (deployment (unwrap! (map-get? deployments { deployment-id: deployment-id }) ERR-DEPLOYMENT-NOT-FOUND))
      (bug (unwrap! (map-get? deployment-bugs { deployment-id: deployment-id, bug-index: bug-index }) ERR-DEPLOYMENT-NOT-FOUND))
    )
    ;; Only deployer can mark bugs as fixed
    (asserts! (is-eq tx-sender (get deployer deployment)) ERR-NOT-AUTHORIZED)
    (asserts! (not (get fixed bug)) ERR-INVALID-PARAMETERS)
    
    ;; Update bug status
    (map-set deployment-bugs
      { deployment-id: deployment-id, bug-index: bug-index }
      (merge bug { fixed: true })
    )
    
    (ok true)
  )
)

;; Public function: Trigger a rollback
(define-public (trigger-rollback (deployment-id uint))
  (let
    (
      (deployment (unwrap! (map-get? deployments { deployment-id: deployment-id }) ERR-DEPLOYMENT-NOT-FOUND))
    )
    ;; Only deployer can trigger rollback
    (asserts! (is-eq tx-sender (get deployer deployment)) ERR-NOT-AUTHORIZED)
    (asserts! (get is-active deployment) ERR-DEPLOYMENT-NOT-FOUND)
    
    ;; Update rollback count
    (map-set deployments
      { deployment-id: deployment-id }
      (merge deployment {
        rollback-count: (+ (get rollback-count deployment) u1)
      })
    )
    
    (ok true)
  )
)

;; Public function: Deactivate a deployment
(define-public (deactivate-deployment (deployment-id uint))
  (let
    (
      (deployment (unwrap! (map-get? deployments { deployment-id: deployment-id }) ERR-DEPLOYMENT-NOT-FOUND))
    )
    ;; Only deployer or contract owner can deactivate
    (asserts! (or (is-eq tx-sender (get deployer deployment)) (is-eq tx-sender (var-get contract-owner))) ERR-NOT-AUTHORIZED)
    
    ;; Deactivate deployment
    (map-set deployments
      { deployment-id: deployment-id }
      (merge deployment { is-active: false })
    )
    
    (ok true)
  )
)

;; Read-only function: Get deployment information
(define-read-only (get-deployment-info (deployment-id uint))
  (map-get? deployments { deployment-id: deployment-id })
)

;; Read-only function: Get bug details
(define-read-only (get-bug-info (deployment-id uint) (bug-index uint))
  (map-get? deployment-bugs { deployment-id: deployment-id, bug-index: bug-index })
)

;; Read-only function: Get cascade history
(define-read-only (get-cascade-history (deployment-id uint))
  (map-get? bug-cascade-history { deployment-id: deployment-id })
)

;; Read-only function: Get deployer statistics
(define-read-only (get-deployer-stats (deployer principal))
  (map-get? deployer-stats { deployer: deployer })
)

;; Read-only function: Calculate total embarrassment score for deployment
(define-read-only (calculate-total-embarrassment (deployment-id uint))
  (match (map-get? deployments { deployment-id: deployment-id })
    deployment (ok (get total-embarrassment-score deployment))
    ERR-DEPLOYMENT-NOT-FOUND
  )
)

;; Read-only function: Get global statistics
(define-read-only (get-global-stats)
  (ok {
    total-deployments: (var-get total-deployments),
    total-bugs: (var-get total-bugs-recorded),
    deployment-counter: (var-get deployment-counter)
  })
)

;; Read-only function: Get contract owner
(define-read-only (get-contract-owner)
  (ok (var-get contract-owner))
)

;; Private function: Calculate embarrassment level
(define-private (calculate-embarrassment (severity uint) (introduced-count uint))
  (let
    (
      (base-score (* severity EMBARRASSMENT-MULTIPLIER))
      (cascade-penalty (* introduced-count CASCADE-FACTOR))
    )
    (+ base-score cascade-penalty)
  )
)

;; Private function: Update cascade history
(define-private (update-cascade-history (deployment-id uint) (new-bugs uint) (timestamp uint))
  (match (map-get? bug-cascade-history { deployment-id: deployment-id })
    cascade
    (begin
      (map-set bug-cascade-history
        { deployment-id: deployment-id }
        {
          max-cascade-depth: (if (> new-bugs (get max-cascade-depth cascade)) 
                                new-bugs 
                                (get max-cascade-depth cascade)),
          total-cascade-events: (+ (get total-cascade-events cascade) u1),
          last-cascade-time: timestamp
        }
      )
      true
    )
    false
  )
)

;; Private function: Update deployer statistics
(define-private (update-deployer-stats (deployer principal) (deployment-id uint) (timestamp uint))
  (match (map-get? deployer-stats { deployer: deployer })
    stats
    (map-set deployer-stats
      { deployer: deployer }
      {
        total-deployments: (+ (get total-deployments stats) u1),
        total-bugs-created: (get total-bugs-created stats),
        highest-embarrassment: (get highest-embarrassment stats),
        last-deployment-time: timestamp
      }
    )
    (map-set deployer-stats
      { deployer: deployer }
      {
        total-deployments: u1,
        total-bugs-created: u0,
        highest-embarrassment: u0,
        last-deployment-time: timestamp
      }
    )
  )
)

