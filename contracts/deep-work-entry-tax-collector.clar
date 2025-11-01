;; deep-work-entry-tax-collector
;; Levies a 23-minute toll every time you glance at a tab
;; Based on research showing it takes an average of 23 minutes to return to deep work
;; after an interruption, this contract quantifies the cognitive switching cost.

;; Constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-NOT-AUTHORIZED (err u200))
(define-constant ERR-SESSION-NOT-FOUND (err u201))
(define-constant ERR-SESSION-ALREADY-ACTIVE (err u202))
(define-constant ERR-NO-ACTIVE-SESSION (err u203))
(define-constant ERR-INVALID-PARAMETERS (err u204))
(define-constant ERR-SWITCH-NOT-FOUND (err u205))
(define-constant ERR-SESSION-ENDED (err u206))

;; Time constants (in minutes represented as uint)
(define-constant CONTEXT-SWITCH-TAX u23)      ;; 23 minute penalty per switch
(define-constant DEEP-WORK-THRESHOLD u90)     ;; 90 minutes minimum for deep work
(define-constant SHALLOW-WORK-THRESHOLD u30)  ;; 30 minutes or less is shallow work
(define-constant RECOVERY-BASELINE u15)       ;; 15 minutes base recovery time

;; Tax multipliers for different severities (basis points)
(define-constant TAX-MINIMAL u100)    ;; 1x - single glance
(define-constant TAX-MODERATE u150)   ;; 1.5x - brief interaction
(define-constant TAX-SEVERE u230)     ;; 2.3x - extended distraction
(define-constant TAX-CRITICAL u300)   ;; 3x - full context loss

;; Session quality thresholds
(define-constant QUALITY-EXCELLENT u90)
(define-constant QUALITY-GOOD u70)
(define-constant QUALITY-FAIR u50)
(define-constant QUALITY-POOR u30)

;; Data Variables
(define-data-var session-counter uint u0)
(define-data-var switch-counter uint u0)
(define-data-var total-tax-collected uint u0)
(define-data-var global-productivity-loss uint u0)

;; Data Maps

;; Track deep work sessions
(define-map work-sessions
  { session-id: uint }
  {
    user: principal,
    start-time: uint,
    planned-duration: uint,
    actual-duration: uint,
    switch-count: uint,
    total-tax-paid: uint,
    session-quality: uint,
    is-active: bool,
    ended-at: uint
  }
)

;; Record individual context switches
(define-map context-switches
  { switch-id: uint }
  {
    session-id: uint,
    user: principal,
    switch-time: uint,
    interruption-type: (string-ascii 50),
    severity: uint,
    tax-amount: uint,
    recovery-time: uint,
    notes: (string-ascii 200)
  }
)

;; Track accumulated time debt per user
(define-map time-debt
  { user: principal }
  {
    total-switches: uint,
    total-tax-minutes: uint,
    total-sessions: uint,
    successful-sessions: uint,
    failed-sessions: uint,
    average-session-quality: uint,
    last-session-time: uint
  }
)

;; Track session productivity metrics
(define-map session-metrics
  { session-id: uint }
  {
    focus-integrity: uint,
    interruption-frequency: uint,
    recovery-efficiency: uint,
    productivity-index: uint,
    time-debt-accumulated: uint
  }
)

;; Track active sessions per user
(define-map active-sessions
  { user: principal }
  { session-id: uint }
)

;; Read-only functions

(define-read-only (get-session (session-id uint))
  (map-get? work-sessions { session-id: session-id })
)

(define-read-only (get-context-switch (switch-id uint))
  (map-get? context-switches { switch-id: switch-id })
)

(define-read-only (get-user-time-debt (user principal))
  (map-get? time-debt { user: user })
)

(define-read-only (get-session-metrics (session-id uint))
  (map-get? session-metrics { session-id: session-id })
)

(define-read-only (get-active-session (user principal))
  (map-get? active-sessions { user: user })
)

(define-read-only (get-session-counter)
  (ok (var-get session-counter))
)

(define-read-only (get-switch-counter)
  (ok (var-get switch-counter))
)

(define-read-only (get-total-tax-collected)
  (ok (var-get total-tax-collected))
)

(define-read-only (get-global-productivity-loss)
  (ok (var-get global-productivity-loss))
)

(define-read-only (calculate-tax (severity uint))
  (ok
    (let
      (
        (base-tax CONTEXT-SWITCH-TAX)
        (multiplier (if (is-eq severity u1)
          TAX-MINIMAL
          (if (is-eq severity u2)
            TAX-MODERATE
            (if (is-eq severity u3)
              TAX-SEVERE
              TAX-CRITICAL
            )
          )
        ))
      )
      (/ (* base-tax multiplier) u100)
    )
  )
)

(define-read-only (calculate-session-quality (planned uint) (actual uint) (switches uint))
  (ok
    (let
      (
        (duration-ratio (if (> planned u0) (/ (* actual u100) planned) u0))
        (switch-penalty (* switches u10))
        (base-quality (if (>= duration-ratio u80) u100 duration-ratio))
        (quality-after-penalty (if (> base-quality switch-penalty)
          (- base-quality switch-penalty)
          u0))
      )
      (if (> quality-after-penalty u100) u100 quality-after-penalty)
    )
  )
)

(define-read-only (calculate-recovery-time (severity uint) (recent-switches uint))
  (ok
    (let
      (
        (base-recovery RECOVERY-BASELINE)
        (severity-multiplier (+ u100 (* severity u50)))
        (frequency-penalty (* recent-switches u5))
        (total-recovery (/ (* base-recovery severity-multiplier) u100))
      )
      (+ total-recovery frequency-penalty)
    )
  )
)

;; Public functions

(define-public (start-deep-work-session (planned-duration uint))
  (let
    (
      (new-session-id (+ (var-get session-counter) u1))
      (existing-active (get-active-session tx-sender))
    )
    (asserts! (is-none existing-active) ERR-SESSION-ALREADY-ACTIVE)
    (asserts! (>= planned-duration SHALLOW-WORK-THRESHOLD) ERR-INVALID-PARAMETERS)
    
    (map-set work-sessions
      { session-id: new-session-id }
      {
        user: tx-sender,
        start-time: stacks-block-height,
        planned-duration: planned-duration,
        actual-duration: u0,
        switch-count: u0,
        total-tax-paid: u0,
        session-quality: u100,
        is-active: true,
        ended-at: u0
      }
    )
    
    (map-set session-metrics
      { session-id: new-session-id }
      {
        focus-integrity: u100,
        interruption-frequency: u0,
        recovery-efficiency: u100,
        productivity-index: u100,
        time-debt-accumulated: u0
      }
    )
    
    (map-set active-sessions
      { user: tx-sender }
      { session-id: new-session-id }
    )
    
    (var-set session-counter new-session-id)
    (ok new-session-id)
  )
)

(define-public (record-context-switch (interruption-type (string-ascii 50)) (severity uint) (notes (string-ascii 200)))
  (let
    (
      (active-session-data (unwrap! (get-active-session tx-sender) ERR-NO-ACTIVE-SESSION))
      (session-id (get session-id active-session-data))
      (session-data (unwrap! (get-session session-id) ERR-SESSION-NOT-FOUND))
      (new-switch-id (+ (var-get switch-counter) u1))
      (tax-amount (unwrap-panic (calculate-tax severity)))
      (recovery (unwrap-panic (calculate-recovery-time severity (get switch-count session-data))))
      (metrics-data (unwrap! (get-session-metrics session-id) ERR-SESSION-NOT-FOUND))
    )
    (asserts! (is-eq (get user session-data) tx-sender) ERR-NOT-AUTHORIZED)
    (asserts! (get is-active session-data) ERR-SESSION-ENDED)
    (asserts! (and (>= severity u1) (<= severity u4)) ERR-INVALID-PARAMETERS)
    
    ;; Record the context switch
    (map-set context-switches
      { switch-id: new-switch-id }
      {
        session-id: session-id,
        user: tx-sender,
        switch-time: stacks-block-height,
        interruption-type: interruption-type,
        severity: severity,
        tax-amount: tax-amount,
        recovery-time: recovery,
        notes: notes
      }
    )
    
    ;; Update session data
    (map-set work-sessions
      { session-id: session-id }
      (merge session-data {
        switch-count: (+ (get switch-count session-data) u1),
        total-tax-paid: (+ (get total-tax-paid session-data) tax-amount)
      })
    )
    
    ;; Update session metrics
    (let
      (
        (new-switch-count (+ (get switch-count session-data) u1))
        (new-tax-total (+ (get total-tax-paid session-data) tax-amount))
        (focus-degradation (min u20 (* severity u5)))
        (new-focus (if (> (get focus-integrity metrics-data) focus-degradation)
          (- (get focus-integrity metrics-data) focus-degradation)
          u0))
      )
      (map-set session-metrics
        { session-id: session-id }
        (merge metrics-data {
          focus-integrity: new-focus,
          interruption-frequency: new-switch-count,
          time-debt-accumulated: new-tax-total
        })
      )
    )
    
    ;; Update global counters
    (var-set switch-counter new-switch-id)
    (var-set total-tax-collected (+ (var-get total-tax-collected) tax-amount))
    (var-set global-productivity-loss (+ (var-get global-productivity-loss) (+ tax-amount recovery)))
    
    (ok new-switch-id)
  )
)

(define-public (end-deep-work-session)
  (let
    (
      (active-session-data (unwrap! (get-active-session tx-sender) ERR-NO-ACTIVE-SESSION))
      (session-id (get session-id active-session-data))
      (session-data (unwrap! (get-session session-id) ERR-SESSION-NOT-FOUND))
      (actual-duration (- stacks-block-height (get start-time session-data)))
      (quality (unwrap-panic (calculate-session-quality 
        (get planned-duration session-data)
        actual-duration
        (get switch-count session-data))))
      (user-debt (default-to
        { total-switches: u0, total-tax-minutes: u0, total-sessions: u0, successful-sessions: u0, failed-sessions: u0, average-session-quality: u0, last-session-time: u0 }
        (get-user-time-debt tx-sender)))
      (is-successful (>= quality QUALITY-FAIR))
    )
    (asserts! (is-eq (get user session-data) tx-sender) ERR-NOT-AUTHORIZED)
    (asserts! (get is-active session-data) ERR-SESSION-ENDED)
    
    ;; End the session
    (map-set work-sessions
      { session-id: session-id }
      (merge session-data {
        actual-duration: actual-duration,
        session-quality: quality,
        is-active: false,
        ended-at: stacks-block-height
      })
    )
    
    ;; Update user time debt
    (map-set time-debt
      { user: tx-sender }
      {
        total-switches: (+ (get total-switches user-debt) (get switch-count session-data)),
        total-tax-minutes: (+ (get total-tax-minutes user-debt) (get total-tax-paid session-data)),
        total-sessions: (+ (get total-sessions user-debt) u1),
        successful-sessions: (+ (get successful-sessions user-debt) (if is-successful u1 u0)),
        failed-sessions: (+ (get failed-sessions user-debt) (if is-successful u0 u1)),
        average-session-quality: (/ (+ (* (get average-session-quality user-debt) (get total-sessions user-debt)) quality) (+ (get total-sessions user-debt) u1)),
        last-session-time: stacks-block-height
      }
    )
    
    ;; Remove from active sessions
    (map-delete active-sessions { user: tx-sender })
    
    (ok {
      session-id: session-id,
      quality: quality,
      duration: actual-duration,
      tax-paid: (get total-tax-paid session-data),
      switches: (get switch-count session-data)
    })
  )
)

(define-public (abandon-session)
  (let
    (
      (active-session-data (unwrap! (get-active-session tx-sender) ERR-NO-ACTIVE-SESSION))
      (session-id (get session-id active-session-data))
      (session-data (unwrap! (get-session session-id) ERR-SESSION-NOT-FOUND))
    )
    (asserts! (is-eq (get user session-data) tx-sender) ERR-NOT-AUTHORIZED)
    (asserts! (get is-active session-data) ERR-SESSION-ENDED)
    
    (map-set work-sessions
      { session-id: session-id }
      (merge session-data {
        actual-duration: (- stacks-block-height (get start-time session-data)),
        session-quality: u0,
        is-active: false,
        ended-at: stacks-block-height
      })
    )
    
    (map-delete active-sessions { user: tx-sender })
    
    (ok true)
  )
)

;; Private functions

(define-private (min (a uint) (b uint))
  (if (< a b) a b)
)

(define-private (max (a uint) (b uint))
  (if (> a b) a b)
)

;; title: deep-work-entry-tax-collector
;; version:
;; summary:
;; description:

;; traits
;;

;; token definitions
;;

;; constants
;;

;; data vars
;;

;; data maps
;;

;; public functions
;;

;; read only functions
;;

;; private functions
;;

