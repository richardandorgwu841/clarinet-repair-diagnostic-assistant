;; title: preventive-maintenance-scheduling
;; version: 1.0.0
;; summary: Preventive maintenance scheduling system for clarinet care
;; description: Creates maintenance schedules and tracks service history

;; Constants for error handling
(define-constant ERR-NOT-AUTHORIZED (err u200))
(define-constant ERR-SCHEDULE-NOT-FOUND (err u201))
(define-constant ERR-INVALID-FREQUENCY (err u202))
(define-constant ERR-MAINTENANCE-NOT-FOUND (err u203))
(define-constant ERR-INVALID-INPUT (err u204))
(define-constant ERR-ALREADY-EXISTS (err u205))
(define-constant ERR-INVALID-DATE (err u206))

;; Contract owner
(define-constant CONTRACT-OWNER tx-sender)

;; Playing frequency constants
(define-constant FREQUENCY-OCCASIONAL u1)  ;; < 5 hours/week
(define-constant FREQUENCY-REGULAR u2)     ;; 5-15 hours/week
(define-constant FREQUENCY-INTENSIVE u3)   ;; 15-30 hours/week
(define-constant FREQUENCY-PROFESSIONAL u4) ;; > 30 hours/week

;; Maintenance priority levels
(define-constant PRIORITY-LOW u1)
(define-constant PRIORITY-MEDIUM u2)
(define-constant PRIORITY-HIGH u3)
(define-constant PRIORITY-URGENT u4)

;; Service intervals (in blocks, approximately days)
(define-constant DAILY-INTERVAL u144)
(define-constant WEEKLY-INTERVAL u1008)
(define-constant MONTHLY-INTERVAL u4320)
(define-constant QUARTERLY-INTERVAL u12960)
(define-constant ANNUAL-INTERVAL u52560)

;; Data variables
(define-data-var schedule-counter uint u0)
(define-data-var maintenance-record-counter uint u0)
(define-data-var reminder-counter uint u0)
(define-data-var total-maintenance-tasks uint u0)

;; User maintenance schedule
(define-map maintenance-schedules
  { schedule-id: uint }
  {
    user: principal,
    instrument-model: (string-ascii 100),
    playing-frequency: uint,
    environment-type: (string-ascii 50),
    last-professional-service: uint,
    next-service-due: uint,
    created-at: uint,
    active: bool
  }
)

;; Maintenance task records
(define-map maintenance-records
  { record-id: uint }
  {
    user: principal,
    schedule-id: uint,
    task-description: (string-ascii 300),
    task-type: (string-ascii 50),
    completed: bool,
    completion-date: uint,
    performed-by: (string-ascii 100),
    notes: (string-ascii 500),
    timestamp: uint
  }
)

;; Reminder settings
(define-map reminders
  { reminder-id: uint }
  {
    user: principal,
    task-name: (string-ascii 150),
    description: (string-ascii 300),
    interval: uint,
    priority: uint,
    last-sent: uint,
    next-due: uint,
    enabled: bool
  }
)

;; Maintenance task templates
(define-map task-templates
  { task-type: (string-ascii 50) }
  {
    task-name: (string-ascii 150),
    description: (string-ascii 500),
    frequency-recommendation: uint,
    video-tutorial-link: (string-ascii 200),
    estimated-duration: uint,
    difficulty-level: uint
  }
)

;; Service history tracking
(define-map service-history
  { user: principal, service-id: uint }
  {
    service-date: uint,
    service-type: (string-ascii 100),
    technician: (string-ascii 100),
    issues-found: (string-ascii 500),
    repairs-performed: (string-ascii 500),
    cost: uint,
    next-recommended-service: uint
  }
)

;; Environmental impact tracking
(define-map environmental-conditions
  { user: principal }
  {
    humidity-level: (string-ascii 20),
    temperature-range: (string-ascii 30),
    storage-conditions: (string-ascii 100),
    adjustment-factor: uint
  }
)

;; Public function: Create maintenance schedule
(define-public (create-schedule (model (string-ascii 100)) (frequency uint) 
                                (environment (string-ascii 50)) (last-service uint))
  (let
    (
      (new-schedule-id (+ (var-get schedule-counter) u1))
      (service-interval (calculate-service-interval frequency))
      (next-service (+ stacks-block-height service-interval))
    )
    (asserts! (is-valid-frequency frequency) ERR-INVALID-FREQUENCY)
    (asserts! (> (len model) u0) ERR-INVALID-INPUT)
    (asserts! (> (len environment) u0) ERR-INVALID-INPUT)
    
    (map-set maintenance-schedules
      { schedule-id: new-schedule-id }
      {
        user: tx-sender,
        instrument-model: model,
        playing-frequency: frequency,
        environment-type: environment,
        last-professional-service: last-service,
        next-service-due: next-service,
        created-at: stacks-block-height,
        active: true
      }
    )
    
    (var-set schedule-counter new-schedule-id)
    (ok new-schedule-id)
  )
)

;; Public function: Record maintenance task
(define-public (record-maintenance (schedule-id uint) (description (string-ascii 300))
                                   (task-type (string-ascii 50)) (performed-by (string-ascii 100))
                                   (notes (string-ascii 500)))
  (let
    (
      (new-record-id (+ (var-get maintenance-record-counter) u1))
      (schedule-data (map-get? maintenance-schedules { schedule-id: schedule-id }))
    )
    (asserts! (is-some schedule-data) ERR-SCHEDULE-NOT-FOUND)
    (asserts! (> (len description) u0) ERR-INVALID-INPUT)
    (asserts! (> (len task-type) u0) ERR-INVALID-INPUT)
    
    (map-set maintenance-records
      { record-id: new-record-id }
      {
        user: tx-sender,
        schedule-id: schedule-id,
        task-description: description,
        task-type: task-type,
        completed: true,
        completion-date: stacks-block-height,
        performed-by: performed-by,
        notes: notes,
        timestamp: stacks-block-height
      }
    )
    
    (var-set maintenance-record-counter new-record-id)
    (var-set total-maintenance-tasks (+ (var-get total-maintenance-tasks) u1))
    (ok new-record-id)
  )
)

;; Public function: Create reminder
(define-public (create-reminder (task-name (string-ascii 150)) (description (string-ascii 300))
                                (interval uint) (priority uint))
  (let
    (
      (new-reminder-id (+ (var-get reminder-counter) u1))
      (next-due-date (+ stacks-block-height interval))
    )
    (asserts! (> (len task-name) u0) ERR-INVALID-INPUT)
    (asserts! (is-valid-priority priority) ERR-INVALID-INPUT)
    (asserts! (> interval u0) ERR-INVALID-INPUT)
    
    (map-set reminders
      { reminder-id: new-reminder-id }
      {
        user: tx-sender,
        task-name: task-name,
        description: description,
        interval: interval,
        priority: priority,
        last-sent: stacks-block-height,
        next-due: next-due-date,
        enabled: true
      }
    )
    
    (var-set reminder-counter new-reminder-id)
    (ok new-reminder-id)
  )
)

;; Public function: Add task template
(define-public (add-task-template (task-type (string-ascii 50)) (name (string-ascii 150))
                                  (description (string-ascii 500)) (frequency uint)
                                  (video-link (string-ascii 200)) (duration uint)
                                  (difficulty uint))
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
    (asserts! (> (len task-type) u0) ERR-INVALID-INPUT)
    (asserts! (> (len name) u0) ERR-INVALID-INPUT)
    
    (map-set task-templates
      { task-type: task-type }
      {
        task-name: name,
        description: description,
        frequency-recommendation: frequency,
        video-tutorial-link: video-link,
        estimated-duration: duration,
        difficulty-level: difficulty
      }
    )
    (ok true)
  )
)

;; Public function: Update environmental conditions
(define-public (update-environment (humidity (string-ascii 20)) (temperature (string-ascii 30))
                                   (storage (string-ascii 100)) (adjustment uint))
  (begin
    (asserts! (> (len humidity) u0) ERR-INVALID-INPUT)
    (asserts! (> (len temperature) u0) ERR-INVALID-INPUT)
    
    (map-set environmental-conditions
      { user: tx-sender }
      {
        humidity-level: humidity,
        temperature-range: temperature,
        storage-conditions: storage,
        adjustment-factor: adjustment
      }
    )
    (ok true)
  )
)

;; Public function: Update reminder status
(define-public (update-reminder-status (reminder-id uint) (enabled bool))
  (let
    (
      (reminder-data (unwrap! (map-get? reminders { reminder-id: reminder-id }) ERR-MAINTENANCE-NOT-FOUND))
    )
    (asserts! (is-eq (get user reminder-data) tx-sender) ERR-NOT-AUTHORIZED)
    
    (map-set reminders
      { reminder-id: reminder-id }
      (merge reminder-data { enabled: enabled })
    )
    (ok true)
  )
)

;; Public function: Update schedule next service date
(define-public (update-next-service (schedule-id uint) (new-date uint))
  (let
    (
      (schedule-data (unwrap! (map-get? maintenance-schedules { schedule-id: schedule-id }) ERR-SCHEDULE-NOT-FOUND))
    )
    (asserts! (is-eq (get user schedule-data) tx-sender) ERR-NOT-AUTHORIZED)
    (asserts! (> new-date stacks-block-height) ERR-INVALID-DATE)
    
    (map-set maintenance-schedules
      { schedule-id: schedule-id }
      (merge schedule-data { next-service-due: new-date })
    )
    (ok true)
  )
)

;; Read-only function: Get schedule details
(define-read-only (get-schedule (schedule-id uint))
  (map-get? maintenance-schedules { schedule-id: schedule-id })
)

;; Read-only function: Get maintenance record
(define-read-only (get-maintenance-record (record-id uint))
  (map-get? maintenance-records { record-id: record-id })
)

;; Read-only function: Get reminder details
(define-read-only (get-reminder (reminder-id uint))
  (map-get? reminders { reminder-id: reminder-id })
)

;; Read-only function: Get task template
(define-read-only (get-task-template (task-type (string-ascii 50)))
  (map-get? task-templates { task-type: task-type })
)

;; Read-only function: Get environmental conditions
(define-read-only (get-environment (user principal))
  (map-get? environmental-conditions { user: user })
)

;; Read-only function: Get total maintenance tasks
(define-read-only (get-total-tasks)
  (ok (var-get total-maintenance-tasks))
)

;; Read-only function: Check if service is due
(define-read-only (is-service-due (schedule-id uint))
  (let
    (
      (schedule-data (unwrap! (map-get? maintenance-schedules { schedule-id: schedule-id }) ERR-SCHEDULE-NOT-FOUND))
      (next-service (get next-service-due schedule-data))
    )
    (ok (>= stacks-block-height next-service))
  )
)

;; Read-only function: Calculate days until next service
(define-read-only (days-until-service (schedule-id uint))
  (let
    (
      (schedule-data (unwrap! (map-get? maintenance-schedules { schedule-id: schedule-id }) ERR-SCHEDULE-NOT-FOUND))
      (next-service (get next-service-due schedule-data))
      (blocks-remaining (if (> next-service stacks-block-height) 
                           (- next-service stacks-block-height) 
                           u0))
    )
    (ok (/ blocks-remaining u144))
  )
)

;; Read-only function: Get schedule count
(define-read-only (get-schedule-count)
  (ok (var-get schedule-counter))
)

;; Private function: Calculate service interval based on frequency
(define-private (calculate-service-interval (frequency uint))
  (if (is-eq frequency FREQUENCY-PROFESSIONAL)
    MONTHLY-INTERVAL
    (if (is-eq frequency FREQUENCY-INTENSIVE)
      QUARTERLY-INTERVAL
      (if (is-eq frequency FREQUENCY-REGULAR)
        (* QUARTERLY-INTERVAL u2)
        ANNUAL-INTERVAL
      )
    )
  )
)

;; Private function: Validate frequency level
(define-private (is-valid-frequency (frequency uint))
  (and (>= frequency FREQUENCY-OCCASIONAL) (<= frequency FREQUENCY-PROFESSIONAL))
)

;; Private function: Validate priority level
(define-private (is-valid-priority (priority uint))
  (and (>= priority PRIORITY-LOW) (<= priority PRIORITY-URGENT))
)

