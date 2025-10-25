;; title: premature-optimization-suggester
;; version: 1.0.0
;; summary: Recommends complex refactors for code that runs infrequently
;; description: A smart contract that tracks optimization suggestions, execution frequency,
;;              and measures actual performance improvements from premature optimizations

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u200))
(define-constant err-not-found (err u201))
(define-constant err-already-exists (err u202))
(define-constant err-invalid-status (err u203))
(define-constant err-unauthorized (err u204))
(define-constant err-invalid-complexity (err u205))
(define-constant err-invalid-frequency (err u206))

;; Status constants
(define-constant status-proposed u1)
(define-constant status-under-review u2)
(define-constant status-approved u3)
(define-constant status-implemented u4)
(define-constant status-rejected u5)

;; Complexity ratings
(define-constant complexity-trivial u1)
(define-constant complexity-simple u2)
(define-constant complexity-moderate u3)
(define-constant complexity-complex u4)
(define-constant complexity-extreme u5)

;; Execution frequency thresholds (executions per day)
(define-constant freq-once-daily u1)
(define-constant freq-few-daily u5)
(define-constant freq-hourly u24)
(define-constant freq-frequent u100)
(define-constant freq-very-frequent u1000)

;; Data Variables
(define-data-var optimization-counter uint u0)
(define-data-var total-approved uint u0)
(define-data-var total-implemented uint u0)
(define-data-var total-rejected uint u0)
(define-data-var total-time-saved uint u0)

;; Data Maps
(define-map optimizations
  { optimization-id: uint }
  {
    proposer: principal,
    code-section: (string-ascii 200),
    file-path: (string-ascii 200),
    description: (string-ascii 500),
    optimization-details: (string-ascii 800),
    complexity-rating: uint,
    estimated-time-savings: uint,
    execution-frequency: uint,
    status: uint,
    proposed-at: uint,
    resolved-at: uint,
    implemented-at: uint,
    resolver: (optional principal)
  }
)

(define-map optimization-metrics
  { optimization-id: uint }
  {
    before-execution-time: uint,
    after-execution-time: uint,
    actual-time-savings: uint,
    implementation-effort: uint,
    roi-score: uint,
    measurement-count: uint
  }
)

(define-map code-section-stats
  { file-path: (string-ascii 200), code-section: (string-ascii 200) }
  {
    optimization-count: uint,
    last-optimization-id: uint,
    total-executions: uint,
    avg-execution-time: uint,
    last-measured: uint
  }
)

(define-map proposer-reputation
  { proposer: principal }
  {
    total-proposed: uint,
    approved-count: uint,
    implemented-count: uint,
    rejected-count: uint,
    total-roi-score: uint,
    reputation-points: uint
  }
)

;; Private Functions
(define-private (validate-complexity (complexity uint))
  (or
    (is-eq complexity complexity-trivial)
    (or
      (is-eq complexity complexity-simple)
      (or
        (is-eq complexity complexity-moderate)
        (or (is-eq complexity complexity-complex) (is-eq complexity complexity-extreme))
      )
    )
  )
)

(define-private (calculate-roi-score (time-savings uint) (effort uint) (frequency uint))
  (if (> effort u0)
    (/ (* time-savings frequency) effort)
    u0
  )
)

(define-private (update-proposer-reputation (proposer principal) (action (string-ascii 20)))
  (let
    (
      (current-rep (default-to
        { total-proposed: u0, approved-count: u0, implemented-count: u0, rejected-count: u0, total-roi-score: u0, reputation-points: u0 }
        (map-get? proposer-reputation { proposer: proposer })
      ))
    )
    (if (is-eq action "propose")
      (map-set proposer-reputation
        { proposer: proposer }
        (merge current-rep { total-proposed: (+ (get total-proposed current-rep) u1) })
      )
      (if (is-eq action "approve")
        (map-set proposer-reputation
          { proposer: proposer }
          (merge current-rep {
            approved-count: (+ (get approved-count current-rep) u1),
            reputation-points: (+ (get reputation-points current-rep) u15)
          })
        )
        (if (is-eq action "implement")
          (map-set proposer-reputation
            { proposer: proposer }
            (merge current-rep {
              implemented-count: (+ (get implemented-count current-rep) u1),
              reputation-points: (+ (get reputation-points current-rep) u30)
            })
          )
          (if (is-eq action "reject")
            (map-set proposer-reputation
              { proposer: proposer }
              (merge current-rep {
                rejected-count: (+ (get rejected-count current-rep) u1),
                reputation-points: (if (> (get reputation-points current-rep) u5) (- (get reputation-points current-rep) u5) u0)
              })
            )
            true
          )
        )
      )
    )
    (ok true)
  )
)

;; Public Functions
(define-public (submit-optimization
  (code-section (string-ascii 200))
  (file-path (string-ascii 200))
  (description (string-ascii 500))
  (optimization-details (string-ascii 800))
  (complexity-rating uint)
  (estimated-time-savings uint)
  (execution-frequency uint)
)
  (let
    (
      (optimization-id (+ (var-get optimization-counter) u1))
      (current-block stacks-block-height)
    )
    (asserts! (validate-complexity complexity-rating) err-invalid-complexity)
    (asserts! (> execution-frequency u0) err-invalid-frequency)
    (var-set optimization-counter optimization-id)
    (map-set optimizations
      { optimization-id: optimization-id }
      {
        proposer: tx-sender,
        code-section: code-section,
        file-path: file-path,
        description: description,
        optimization-details: optimization-details,
        complexity-rating: complexity-rating,
        estimated-time-savings: estimated-time-savings,
        execution-frequency: execution-frequency,
        status: status-proposed,
        proposed-at: current-block,
        resolved-at: u0,
        implemented-at: u0,
        resolver: none
      }
    )
    (let
      (
        (section-stats (default-to
          { optimization-count: u0, last-optimization-id: u0, total-executions: u0, avg-execution-time: u0, last-measured: u0 }
          (map-get? code-section-stats { file-path: file-path, code-section: code-section })
        ))
      )
      (map-set code-section-stats
        { file-path: file-path, code-section: code-section }
        {
          optimization-count: (+ (get optimization-count section-stats) u1),
          last-optimization-id: optimization-id,
          total-executions: (get total-executions section-stats),
          avg-execution-time: (get avg-execution-time section-stats),
          last-measured: current-block
        }
      )
    )
    (unwrap! (update-proposer-reputation tx-sender "propose") err-not-found)
    (ok optimization-id)
  )
)

(define-public (approve-optimization (optimization-id uint))
  (let
    (
      (optimization (unwrap! (map-get? optimizations { optimization-id: optimization-id }) err-not-found))
      (current-block stacks-block-height)
    )
    (asserts! (is-eq (get status optimization) status-proposed) err-invalid-status)
    (map-set optimizations
      { optimization-id: optimization-id }
      (merge optimization {
        status: status-approved,
        resolved-at: current-block,
        resolver: (some tx-sender)
      })
    )
    (var-set total-approved (+ (var-get total-approved) u1))
    (unwrap! (update-proposer-reputation (get proposer optimization) "approve") err-not-found)
    (ok true)
  )
)

(define-public (reject-optimization (optimization-id uint) (reason (string-ascii 500)))
  (let
    (
      (optimization (unwrap! (map-get? optimizations { optimization-id: optimization-id }) err-not-found))
      (current-block stacks-block-height)
    )
    (asserts! (or (is-eq (get status optimization) status-proposed) (is-eq (get status optimization) status-under-review)) err-invalid-status)
    (map-set optimizations
      { optimization-id: optimization-id }
      (merge optimization {
        status: status-rejected,
        resolved-at: current-block,
        resolver: (some tx-sender)
      })
    )
    (var-set total-rejected (+ (var-get total-rejected) u1))
    (unwrap! (update-proposer-reputation (get proposer optimization) "reject") err-not-found)
    (ok true)
  )
)

(define-public (mark-implemented (optimization-id uint) (implementation-effort uint))
  (let
    (
      (optimization (unwrap! (map-get? optimizations { optimization-id: optimization-id }) err-not-found))
      (current-block stacks-block-height)
    )
    (asserts! (is-eq (get status optimization) status-approved) err-invalid-status)
    (map-set optimizations
      { optimization-id: optimization-id }
      (merge optimization {
        status: status-implemented,
        implemented-at: current-block
      })
    )
    (map-set optimization-metrics
      { optimization-id: optimization-id }
      {
        before-execution-time: u0,
        after-execution-time: u0,
        actual-time-savings: u0,
        implementation-effort: implementation-effort,
        roi-score: u0,
        measurement-count: u0
      }
    )
    (var-set total-implemented (+ (var-get total-implemented) u1))
    (unwrap! (update-proposer-reputation (get proposer optimization) "implement") err-not-found)
    (ok true)
  )
)

(define-public (record-actual-savings
  (optimization-id uint)
  (before-time uint)
  (after-time uint)
)
  (let
    (
      (optimization (unwrap! (map-get? optimizations { optimization-id: optimization-id }) err-not-found))
      (metrics (unwrap! (map-get? optimization-metrics { optimization-id: optimization-id }) err-not-found))
      (time-saved (if (> before-time after-time) (- before-time after-time) u0))
      (roi (calculate-roi-score time-saved (get implementation-effort metrics) (get execution-frequency optimization)))
    )
    (asserts! (is-eq (get status optimization) status-implemented) err-invalid-status)
    (map-set optimization-metrics
      { optimization-id: optimization-id }
      (merge metrics {
        before-execution-time: before-time,
        after-execution-time: after-time,
        actual-time-savings: time-saved,
        roi-score: roi,
        measurement-count: (+ (get measurement-count metrics) u1)
      })
    )
    (var-set total-time-saved (+ (var-get total-time-saved) time-saved))
    (ok true)
  )
)

(define-public (update-execution-frequency
  (file-path (string-ascii 200))
  (code-section (string-ascii 200))
  (executions uint)
  (avg-time uint)
)
  (let
    (
      (current-block stacks-block-height)
      (section-stats (default-to
        { optimization-count: u0, last-optimization-id: u0, total-executions: u0, avg-execution-time: u0, last-measured: u0 }
        (map-get? code-section-stats { file-path: file-path, code-section: code-section })
      ))
    )
    (map-set code-section-stats
      { file-path: file-path, code-section: code-section }
      (merge section-stats {
        total-executions: (+ (get total-executions section-stats) executions),
        avg-execution-time: avg-time,
        last-measured: current-block
      })
    )
    (ok true)
  )
)

;; Read-Only Functions
(define-read-only (get-optimization-details (optimization-id uint))
  (ok (map-get? optimizations { optimization-id: optimization-id }))
)

(define-read-only (get-optimization-metrics (optimization-id uint))
  (ok (map-get? optimization-metrics { optimization-id: optimization-id }))
)

(define-read-only (get-code-section-stats (file-path (string-ascii 200)) (code-section (string-ascii 200)))
  (ok (map-get? code-section-stats { file-path: file-path, code-section: code-section }))
)

(define-read-only (get-proposer-reputation (proposer principal))
  (ok (map-get? proposer-reputation { proposer: proposer }))
)

(define-read-only (get-total-optimizations)
  (ok (var-get optimization-counter))
)

(define-read-only (get-contract-stats)
  (ok {
    total-optimizations: (var-get optimization-counter),
    total-approved: (var-get total-approved),
    total-implemented: (var-get total-implemented),
    total-rejected: (var-get total-rejected),
    total-time-saved: (var-get total-time-saved)
  })
)

