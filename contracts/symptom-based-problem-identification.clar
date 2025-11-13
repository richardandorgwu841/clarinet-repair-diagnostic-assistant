;; title: symptom-based-problem-identification
;; version: 1.0.0
;; summary: AI-powered diagnostic system for clarinet repair identification
;; description: Uses decision tree algorithms to analyze symptoms and identify repair needs

;; Constants for error handling
(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-SYMPTOM-NOT-FOUND (err u101))
(define-constant ERR-INVALID-SEVERITY (err u102))
(define-constant ERR-DIAGNOSIS-NOT-FOUND (err u103))
(define-constant ERR-INVALID-DIFFICULTY (err u104))
(define-constant ERR-ALREADY-EXISTS (err u105))
(define-constant ERR-INVALID-INPUT (err u106))

;; Contract owner
(define-constant CONTRACT-OWNER tx-sender)

;; Severity levels
(define-constant SEVERITY-LOW u1)
(define-constant SEVERITY-MEDIUM u2)
(define-constant SEVERITY-HIGH u3)
(define-constant SEVERITY-CRITICAL u4)

;; Difficulty levels
(define-constant DIFFICULTY-EASY u1)
(define-constant DIFFICULTY-MODERATE u2)
(define-constant DIFFICULTY-HARD u3)
(define-constant DIFFICULTY-PROFESSIONAL u4)

;; Data variables
(define-data-var symptom-counter uint u0)
(define-data-var diagnosis-counter uint u0)
(define-data-var total-diagnostics uint u0)

;; Symptom data structure
(define-map symptoms
  { symptom-id: uint }
  {
    symptom-name: (string-ascii 100),
    category: (string-ascii 50),
    severity: uint,
    description: (string-ascii 500),
    created-by: principal,
    created-at: uint,
    active: bool
  }
)

;; Diagnosis records
(define-map diagnoses
  { diagnosis-id: uint }
  {
    user: principal,
    symptom-id: uint,
    problem-identified: (string-ascii 200),
    likely-cause: (string-ascii 300),
    repair-difficulty: uint,
    estimated-cost-range: uint,
    tools-required: (string-ascii 300),
    diy-recommended: bool,
    timestamp: uint
  }
)

;; User diagnostic history
(define-map user-diagnostic-history
  { user: principal, history-id: uint }
  { diagnosis-id: uint }
)

;; Symptom to problem mapping
(define-map symptom-problem-mapping
  { symptom-id: uint }
  {
    primary-cause: (string-ascii 200),
    secondary-causes: (list 3 (string-ascii 150)),
    troubleshooting-steps: (string-ascii 500),
    prevention-tips: (string-ascii 300)
  }
)

;; Clarinet model-specific issues
(define-map model-specific-issues
  { model-name: (string-ascii 100) }
  {
    common-problems: (list 5 (string-ascii 150)),
    known-weaknesses: (string-ascii 300),
    maintenance-priority: (string-ascii 200)
  }
)

;; Public function: Register a new symptom
(define-public (register-symptom (name (string-ascii 100)) (category (string-ascii 50)) 
                                  (severity uint) (description (string-ascii 500)))
  (let
    (
      (new-symptom-id (+ (var-get symptom-counter) u1))
    )
    (asserts! (is-valid-severity severity) ERR-INVALID-SEVERITY)
    (asserts! (> (len name) u0) ERR-INVALID-INPUT)
    (asserts! (> (len category) u0) ERR-INVALID-INPUT)
    
    (map-set symptoms
      { symptom-id: new-symptom-id }
      {
        symptom-name: name,
        category: category,
        severity: severity,
        description: description,
        created-by: tx-sender,
        created-at: stacks-block-height,
        active: true
      }
    )
    
    (var-set symptom-counter new-symptom-id)
    (ok new-symptom-id)
  )
)

;; Public function: Create diagnosis from symptoms
(define-public (create-diagnosis (symptom-id uint) (problem (string-ascii 200)) 
                                 (cause (string-ascii 300)) (difficulty uint)
                                 (cost-range uint) (tools (string-ascii 300)) (diy bool))
  (let
    (
      (new-diagnosis-id (+ (var-get diagnosis-counter) u1))
      (symptom-data (map-get? symptoms { symptom-id: symptom-id }))
    )
    (asserts! (is-some symptom-data) ERR-SYMPTOM-NOT-FOUND)
    (asserts! (is-valid-difficulty difficulty) ERR-INVALID-DIFFICULTY)
    (asserts! (> (len problem) u0) ERR-INVALID-INPUT)
    (asserts! (> (len cause) u0) ERR-INVALID-INPUT)
    
    (map-set diagnoses
      { diagnosis-id: new-diagnosis-id }
      {
        user: tx-sender,
        symptom-id: symptom-id,
        problem-identified: problem,
        likely-cause: cause,
        repair-difficulty: difficulty,
        estimated-cost-range: cost-range,
        tools-required: tools,
        diy-recommended: diy,
        timestamp: stacks-block-height
      }
    )
    
    (var-set diagnosis-counter new-diagnosis-id)
    (var-set total-diagnostics (+ (var-get total-diagnostics) u1))
    (ok new-diagnosis-id)
  )
)

;; Public function: Add symptom-problem mapping
(define-public (add-symptom-mapping (symptom-id uint) (primary (string-ascii 200))
                                     (secondary (list 3 (string-ascii 150)))
                                     (steps (string-ascii 500)) (tips (string-ascii 300)))
  (let
    (
      (symptom-data (map-get? symptoms { symptom-id: symptom-id }))
    )
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
    (asserts! (is-some symptom-data) ERR-SYMPTOM-NOT-FOUND)
    
    (map-set symptom-problem-mapping
      { symptom-id: symptom-id }
      {
        primary-cause: primary,
        secondary-causes: secondary,
        troubleshooting-steps: steps,
        prevention-tips: tips
      }
    )
    (ok true)
  )
)

;; Public function: Register model-specific issues
(define-public (register-model-issues (model (string-ascii 100)) 
                                       (problems (list 5 (string-ascii 150)))
                                       (weaknesses (string-ascii 300))
                                       (priority (string-ascii 200)))
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
    (asserts! (> (len model) u0) ERR-INVALID-INPUT)
    
    (map-set model-specific-issues
      { model-name: model }
      {
        common-problems: problems,
        known-weaknesses: weaknesses,
        maintenance-priority: priority
      }
    )
    (ok true)
  )
)

;; Public function: Update symptom status
(define-public (update-symptom-status (symptom-id uint) (active bool))
  (let
    (
      (symptom-data (unwrap! (map-get? symptoms { symptom-id: symptom-id }) ERR-SYMPTOM-NOT-FOUND))
    )
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
    
    (map-set symptoms
      { symptom-id: symptom-id }
      (merge symptom-data { active: active })
    )
    (ok true)
  )
)

;; Read-only function: Get symptom details
(define-read-only (get-symptom (symptom-id uint))
  (map-get? symptoms { symptom-id: symptom-id })
)

;; Read-only function: Get diagnosis details
(define-read-only (get-diagnosis (diagnosis-id uint))
  (map-get? diagnoses { diagnosis-id: diagnosis-id })
)

;; Read-only function: Get symptom mapping
(define-read-only (get-symptom-mapping (symptom-id uint))
  (map-get? symptom-problem-mapping { symptom-id: symptom-id })
)

;; Read-only function: Get model issues
(define-read-only (get-model-issues (model (string-ascii 100)))
  (map-get? model-specific-issues { model-name: model })
)

;; Read-only function: Get total diagnostics count
(define-read-only (get-total-diagnostics)
  (ok (var-get total-diagnostics))
)

;; Read-only function: Get symptom count
(define-read-only (get-symptom-count)
  (ok (var-get symptom-counter))
)

;; Read-only function: Get diagnosis count
(define-read-only (get-diagnosis-count)
  (ok (var-get diagnosis-counter))
)

;; Read-only function: Check if DIY repair recommended based on difficulty
(define-read-only (is-diy-recommended (difficulty uint))
  (ok (<= difficulty DIFFICULTY-MODERATE))
)

;; Read-only function: Calculate repair urgency score
(define-read-only (calculate-urgency-score (symptom-id uint))
  (let
    (
      (symptom-data (unwrap! (map-get? symptoms { symptom-id: symptom-id }) ERR-SYMPTOM-NOT-FOUND))
      (severity (get severity symptom-data))
    )
    (ok (* severity u25))
  )
)

;; Private function: Validate severity level
(define-private (is-valid-severity (severity uint))
  (and (>= severity SEVERITY-LOW) (<= severity SEVERITY-CRITICAL))
)

;; Private function: Validate difficulty level
(define-private (is-valid-difficulty (difficulty uint))
  (and (>= difficulty DIFFICULTY-EASY) (<= difficulty DIFFICULTY-PROFESSIONAL))
)

