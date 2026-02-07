;; title: weekend-ruined-probability-index
;; version: 1.0.0
;; summary: Predicts likelihood of weekend disruption from deployments
;; description: Calculates probability scores based on deployment timing, complexity, and historical patterns

;; Constants for error handling
(define-constant ERR-NOT-AUTHORIZED (err u200))
(define-constant ERR-SCENARIO-NOT-FOUND (err u201))
(define-constant ERR-INVALID-PROBABILITY (err u202))
(define-constant ERR-INVALID-PARAMETERS (err u203))
(define-constant ERR-SCENARIO-EXISTS (err u204))
(define-constant ERR-INVALID-TIME (err u205))
(define-constant ERR-MAX-INCIDENTS-REACHED (err u206))

;; Time-based constants (in blocks, ~10 minutes per block)
(define-constant FRIDAY-AFTERNOON-MULTIPLIER u150)
(define-constant FRIDAY-EVENING-MULTIPLIER u200)
(define-constant WEEKEND-MULTIPLIER u100)
(define-constant WEEKDAY-MULTIPLIER u50)

;; Complexity constants
(define-constant COMPLEXITY-LOW u1)
(define-constant COMPLEXITY-MEDIUM u2)
(define-constant COMPLEXITY-HIGH u3)
(define-constant COMPLEXITY-CRITICAL u4)
(define-constant COMPLEXITY-CATASTROPHIC u5)

;; Risk calculation constants
(define-constant RISK-THRESHOLD-LOW u30)
(define-constant RISK-THRESHOLD-MEDIUM u50)
(define-constant RISK-THRESHOLD-HIGH u70)
(define-constant RISK-THRESHOLD-CRITICAL u90)

;; Configuration
(define-constant MAX-PROBABILITY u100)
(define-constant BASE-PROBABILITY u20)
(define-constant MAX-INCIDENTS-PER-SCENARIO u100)

;; Contract owner
(define-data-var contract-owner principal tx-sender)

;; Scenario counter
(define-data-var scenario-counter uint u0)

;; Total scenarios submitted
(define-data-var total-scenarios uint u0)

;; Total incidents recorded
(define-data-var total-incidents uint u0)

;; Average probability across all scenarios
(define-data-var average-probability uint u0)

;; Data map for deployment scenarios
(define-map scenarios
  { scenario-id: uint }
  {
    submitter: principal,
    submission-time: uint,
    deployment-day: uint,
    deployment-hour: uint,
    complexity-level: uint,
    team-size: uint,
    has-tests: bool,
    has-rollback-plan: bool,
    calculated-probability: uint,
    is-active: bool,
    description: (string-ascii 256)
  }
)

;; Data map for actual weekend incidents
(define-map incidents
  { scenario-id: uint, incident-index: uint }
  {
    occurred-at: uint,
    duration-hours: uint,
    severity: uint,
    was-predicted: bool,
    resolution-type: (string-ascii 128),
    developer-count: uint,
    description: (string-ascii 256)
  }
)

;; Map for probability trends over time
(define-map probability-history
  { time-period: uint }
  {
    total-scenarios: uint,
    total-incidents: uint,
    average-probability: uint,
    accuracy-rate: uint
  }
)

;; Map for developer availability status
(define-map developer-status
  { developer: principal }
  {
    total-weekend-incidents: uint,
    total-hours-worked: uint,
    on-call-count: uint,
    last-incident-time: uint,
    availability-score: uint
  }
)

;; Map for time-based risk patterns
(define-map time-risk-patterns
  { day-of-week: uint, hour: uint }
  {
    incident-count: uint,
    total-scenarios: uint,
    risk-multiplier: uint
  }
)

;; Public function: Submit a new deployment scenario
(define-public (submit-scenario
    (description (string-ascii 256))
    (deployment-day uint)
    (deployment-hour uint)
    (complexity uint)
    (team-size uint)
    (has-tests bool)
    (has-rollback-plan bool))
  (let
    (
      (scenario-id (+ (var-get scenario-counter) u1))
      (current-time stacks-block-height)
      (probability (calculate-base-probability deployment-day deployment-hour complexity team-size has-tests has-rollback-plan))
    )
    ;; Validate inputs
    (asserts! (> (len description) u0) ERR-INVALID-PARAMETERS)
    (asserts! (and (>= deployment-day u1) (<= deployment-day u7)) ERR-INVALID-TIME)
    (asserts! (< deployment-hour u24) ERR-INVALID-TIME)
    (asserts! (and (>= complexity COMPLEXITY-LOW) (<= complexity COMPLEXITY-CATASTROPHIC)) ERR-INVALID-PARAMETERS)
    (asserts! (> team-size u0) ERR-INVALID-PARAMETERS)
    (asserts! (<= probability MAX-PROBABILITY) ERR-INVALID-PROBABILITY)
    
    ;; Store scenario
    (map-set scenarios
      { scenario-id: scenario-id }
      {
        submitter: tx-sender,
        submission-time: current-time,
        deployment-day: deployment-day,
        deployment-hour: deployment-hour,
        complexity-level: complexity,
        team-size: team-size,
        has-tests: has-tests,
        has-rollback-plan: has-rollback-plan,
        calculated-probability: probability,
        is-active: true,
        description: description
      }
    )
    
    ;; Update time-based risk patterns
    (update-time-risk-pattern deployment-day deployment-hour)
    
    ;; Update counters
    (var-set scenario-counter scenario-id)
    (var-set total-scenarios (+ (var-get total-scenarios) u1))
    
    ;; Update average probability
    (update-average-probability probability)
    
    (ok { scenario-id: scenario-id, probability: probability })
  )
)

;; Public function: Record an actual weekend incident
(define-public (record-incident
    (scenario-id uint)
    (duration-hours uint)
    (severity uint)
    (was-predicted bool)
    (resolution-type (string-ascii 128))
    (developer-count uint)
    (description (string-ascii 256)))
  (let
    (
      (scenario (unwrap! (map-get? scenarios { scenario-id: scenario-id }) ERR-SCENARIO-NOT-FOUND))
      (current-time stacks-block-height)
      (incident-index (get-incident-count scenario-id))
    )
    ;; Validate inputs
    (asserts! (get is-active scenario) ERR-SCENARIO-NOT-FOUND)
    (asserts! (> duration-hours u0) ERR-INVALID-PARAMETERS)
    (asserts! (and (>= severity COMPLEXITY-LOW) (<= severity COMPLEXITY-CATASTROPHIC)) ERR-INVALID-PARAMETERS)
    (asserts! (> developer-count u0) ERR-INVALID-PARAMETERS)
    (asserts! (> (len description) u0) ERR-INVALID-PARAMETERS)
    (asserts! (< incident-index MAX-INCIDENTS-PER-SCENARIO) ERR-MAX-INCIDENTS-REACHED)
    
    ;; Record incident
    (map-set incidents
      { scenario-id: scenario-id, incident-index: (+ incident-index u1) }
      {
        occurred-at: current-time,
        duration-hours: duration-hours,
        severity: severity,
        was-predicted: was-predicted,
        resolution-type: resolution-type,
        developer-count: developer-count,
        description: description
      }
    )
    
    ;; Update developer status for submitter
    (update-developer-status (get submitter scenario) duration-hours current-time)
    
    ;; Update global incident counter
    (var-set total-incidents (+ (var-get total-incidents) u1))
    
    (ok true)
  )
)

;; Public function: Update scenario status
(define-public (update-scenario-status (scenario-id uint) (is-active bool))
  (let
    (
      (scenario (unwrap! (map-get? scenarios { scenario-id: scenario-id }) ERR-SCENARIO-NOT-FOUND))
    )
    ;; Only submitter or owner can update
    (asserts! (or (is-eq tx-sender (get submitter scenario)) (is-eq tx-sender (var-get contract-owner))) ERR-NOT-AUTHORIZED)
    
    ;; Update status
    (map-set scenarios
      { scenario-id: scenario-id }
      (merge scenario { is-active: is-active })
    )
    
    (ok true)
  )
)

;; Public function: Calculate probability for given parameters
(define-public (calculate-probability
    (deployment-day uint)
    (deployment-hour uint)
    (complexity uint)
    (team-size uint)
    (has-tests bool)
    (has-rollback-plan bool))
  (begin
    ;; Validate inputs
    (asserts! (and (>= deployment-day u1) (<= deployment-day u7)) ERR-INVALID-TIME)
    (asserts! (< deployment-hour u24) ERR-INVALID-TIME)
    (asserts! (and (>= complexity COMPLEXITY-LOW) (<= complexity COMPLEXITY-CATASTROPHIC)) ERR-INVALID-PARAMETERS)
    (asserts! (> team-size u0) ERR-INVALID-PARAMETERS)
    
    (ok (calculate-base-probability deployment-day deployment-hour complexity team-size has-tests has-rollback-plan))
  )
)

;; Read-only function: Get scenario information
(define-read-only (get-scenario-info (scenario-id uint))
  (map-get? scenarios { scenario-id: scenario-id })
)

;; Read-only function: Get incident information
(define-read-only (get-incident-info (scenario-id uint) (incident-index uint))
  (map-get? incidents { scenario-id: scenario-id, incident-index: incident-index })
)

;; Read-only function: Get developer status
(define-read-only (get-developer-status (developer principal))
  (map-get? developer-status { developer: developer })
)

;; Read-only function: Get time risk pattern
(define-read-only (get-time-risk-pattern (day uint) (hour uint))
  (map-get? time-risk-patterns { day-of-week: day, hour: hour })
)

;; Read-only function: Get probability trends
(define-read-only (get-probability-trends (time-period uint))
  (map-get? probability-history { time-period: time-period })
)

;; Read-only function: Get global statistics
(define-read-only (get-global-stats)
  (ok {
    total-scenarios: (var-get total-scenarios),
    total-incidents: (var-get total-incidents),
    average-probability: (var-get average-probability),
    scenario-counter: (var-get scenario-counter)
  })
)

;; Read-only function: Get risk level description
(define-read-only (get-risk-level (probability uint))
  (ok
    (if (< probability RISK-THRESHOLD-LOW)
      "LOW"
      (if (< probability RISK-THRESHOLD-MEDIUM)
        "MEDIUM"
        (if (< probability RISK-THRESHOLD-HIGH)
          "HIGH"
          (if (< probability RISK-THRESHOLD-CRITICAL)
            "CRITICAL"
            "CATASTROPHIC"
          )
        )
      )
    )
  )
)

;; Read-only function: Get contract owner
(define-read-only (get-contract-owner)
  (ok (var-get contract-owner))
)

;; Private function: Calculate base probability
(define-private (calculate-base-probability 
    (day uint) 
    (hour uint) 
    (complexity uint) 
    (team-size uint)
    (has-tests bool)
    (has-rollback-plan bool))
  (let
    (
      (time-multiplier (get-time-multiplier day hour))
      (complexity-score (* complexity u15))
      (team-penalty (if (< team-size u3) u20 u0))
      (test-bonus (if has-tests u0 u15))
      (rollback-bonus (if has-rollback-plan u0 u10))
      (raw-probability (+ BASE-PROBABILITY
                         (/ (* complexity-score time-multiplier) u100)
                         team-penalty
                         test-bonus
                         rollback-bonus))
    )
    (if (> raw-probability MAX-PROBABILITY)
      MAX-PROBABILITY
      raw-probability
    )
  )
)

;; Private function: Get time-based multiplier
(define-private (get-time-multiplier (day uint) (hour uint))
  (if (is-eq day u5) ;; Friday
    (if (and (>= hour u16) (< hour u18))
      FRIDAY-AFTERNOON-MULTIPLIER
      (if (>= hour u18)
        FRIDAY-EVENING-MULTIPLIER
        WEEKDAY-MULTIPLIER
      )
    )
    (if (or (is-eq day u6) (is-eq day u7)) ;; Saturday or Sunday
      WEEKEND-MULTIPLIER
      WEEKDAY-MULTIPLIER
    )
  )
)

;; Private function: Update average probability
(define-private (update-average-probability (new-probability uint))
  (let
    (
      (total (var-get total-scenarios))
      (current-avg (var-get average-probability))
      (new-avg (if (is-eq total u0)
                 new-probability
                 (/ (+ (* current-avg total) new-probability) (+ total u1))))
    )
    (var-set average-probability new-avg)
    true
  )
)

;; Private function: Update developer status
(define-private (update-developer-status (developer principal) (hours uint) (timestamp uint))
  (match (map-get? developer-status { developer: developer })
    status
    (map-set developer-status
      { developer: developer }
      {
        total-weekend-incidents: (+ (get total-weekend-incidents status) u1),
        total-hours-worked: (+ (get total-hours-worked status) hours),
        on-call-count: (get on-call-count status),
        last-incident-time: timestamp,
        availability-score: (calculate-availability-score 
                             (+ (get total-weekend-incidents status) u1)
                             (+ (get total-hours-worked status) hours))
      }
    )
    (map-set developer-status
      { developer: developer }
      {
        total-weekend-incidents: u1,
        total-hours-worked: hours,
        on-call-count: u0,
        last-incident-time: timestamp,
        availability-score: u100
      }
    )
  )
)

;; Private function: Calculate availability score
(define-private (calculate-availability-score (incident-count uint) (hours uint))
  (let
    (
      (incident-penalty (* incident-count u5))
      (hour-penalty (/ hours u10))
      (total-penalty (+ incident-penalty hour-penalty))
    )
    (if (> total-penalty u100)
      u0
      (- u100 total-penalty)
    )
  )
)

;; Private function: Update time-based risk patterns
(define-private (update-time-risk-pattern (day uint) (hour uint))
  (match (map-get? time-risk-patterns { day-of-week: day, hour: hour })
    pattern
    (map-set time-risk-patterns
      { day-of-week: day, hour: hour }
      {
        incident-count: (get incident-count pattern),
        total-scenarios: (+ (get total-scenarios pattern) u1),
        risk-multiplier: (get risk-multiplier pattern)
      }
    )
    (map-set time-risk-patterns
      { day-of-week: day, hour: hour }
      {
        incident-count: u0,
        total-scenarios: u1,
        risk-multiplier: (get-time-multiplier day hour)
      }
    )
  )
)

;; Private function: Get incident count for scenario
(define-private (get-incident-count (scenario-id uint))
  (let
    (
      (counter u0)
    )
    ;; This is a simplified version - in production would iterate
    counter
  )
)

