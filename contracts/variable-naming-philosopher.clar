;; title: variable-naming-philosopher
;; version: 1.0.0
;; summary: Suggests more semantic alternatives to variable names in code reviews
;; description: A smart contract that tracks variable naming suggestions, allowing reviewers
;;              to propose semantic improvements and track their adoption status

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-exists (err u102))
(define-constant err-invalid-status (err u103))
(define-constant err-unauthorized (err u104))
(define-constant err-invalid-severity (err u105))

;; Status constants
(define-constant status-pending u1)
(define-constant status-approved u2)
(define-constant status-rejected u3)
(define-constant status-implemented u4)

;; Severity levels
(define-constant severity-low u1)
(define-constant severity-medium u2)
(define-constant severity-high u3)
(define-constant severity-critical u4)

;; Data Variables
(define-data-var suggestion-counter uint u0)
(define-data-var total-approved uint u0)
(define-data-var total-rejected uint u0)
(define-data-var total-implemented uint u0)

;; Data Maps
(define-map suggestions
  { suggestion-id: uint }
  {
    reviewer: principal,
    original-name: (string-ascii 100),
    suggested-name: (string-ascii 100),
    rationale: (string-ascii 500),
    file-path: (string-ascii 200),
    line-number: uint,
    severity: uint,
    status: uint,
    submitted-at: uint,
    resolved-at: uint,
    resolver: (optional principal)
  }
)

(define-map reviewer-stats
  { reviewer: principal }
  {
    total-suggestions: uint,
    approved-count: uint,
    rejected-count: uint,
    implemented-count: uint,
    reputation-score: uint
  }
)

(define-map variable-history
  { file-path: (string-ascii 200), variable-name: (string-ascii 100) }
  {
    suggestion-count: uint,
    last-suggestion-id: uint,
    current-status: uint
  }
)

;; Private Functions
(define-private (update-reviewer-stats (reviewer principal) (stat-type (string-ascii 20)))
  (let
    (
      (current-stats (default-to
        { total-suggestions: u0, approved-count: u0, rejected-count: u0, implemented-count: u0, reputation-score: u0 }
        (map-get? reviewer-stats { reviewer: reviewer })
      ))
    )
    (if (is-eq stat-type "submit")
      (map-set reviewer-stats
        { reviewer: reviewer }
        (merge current-stats { total-suggestions: (+ (get total-suggestions current-stats) u1) })
      )
      (if (is-eq stat-type "approve")
        (map-set reviewer-stats
          { reviewer: reviewer }
          (merge current-stats {
            approved-count: (+ (get approved-count current-stats) u1),
            reputation-score: (+ (get reputation-score current-stats) u10)
          })
        )
        (if (is-eq stat-type "reject")
          (map-set reviewer-stats
            { reviewer: reviewer }
            (merge current-stats { rejected-count: (+ (get rejected-count current-stats) u1) })
          )
          (if (is-eq stat-type "implement")
            (map-set reviewer-stats
              { reviewer: reviewer }
              (merge current-stats {
                implemented-count: (+ (get implemented-count current-stats) u1),
                reputation-score: (+ (get reputation-score current-stats) u25)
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

(define-private (validate-severity (severity uint))
  (or
    (is-eq severity severity-low)
    (or
      (is-eq severity severity-medium)
      (or (is-eq severity severity-high) (is-eq severity severity-critical))
    )
  )
)

;; Public Functions
(define-public (submit-naming-suggestion
  (original-name (string-ascii 100))
  (suggested-name (string-ascii 100))
  (rationale (string-ascii 500))
  (file-path (string-ascii 200))
  (line-number uint)
  (severity uint)
)
  (let
    (
      (suggestion-id (+ (var-get suggestion-counter) u1))
      (current-block stacks-block-height)
    )
    (asserts! (validate-severity severity) err-invalid-severity)
    (var-set suggestion-counter suggestion-id)
    (map-set suggestions
      { suggestion-id: suggestion-id }
      {
        reviewer: tx-sender,
        original-name: original-name,
        suggested-name: suggested-name,
        rationale: rationale,
        file-path: file-path,
        line-number: line-number,
        severity: severity,
        status: status-pending,
        submitted-at: current-block,
        resolved-at: u0,
        resolver: none
      }
    )
    (let
      (
        (var-hist (default-to
          { suggestion-count: u0, last-suggestion-id: u0, current-status: status-pending }
          (map-get? variable-history { file-path: file-path, variable-name: original-name })
        ))
      )
      (map-set variable-history
        { file-path: file-path, variable-name: original-name }
        {
          suggestion-count: (+ (get suggestion-count var-hist) u1),
          last-suggestion-id: suggestion-id,
          current-status: status-pending
        }
      )
    )
    (unwrap! (update-reviewer-stats tx-sender "submit") err-not-found)
    (ok suggestion-id)
  )
)

(define-public (approve-suggestion (suggestion-id uint) (comment (string-ascii 500)))
  (let
    (
      (suggestion (unwrap! (map-get? suggestions { suggestion-id: suggestion-id }) err-not-found))
      (current-block stacks-block-height)
    )
    (asserts! (is-eq (get status suggestion) status-pending) err-invalid-status)
    (map-set suggestions
      { suggestion-id: suggestion-id }
      (merge suggestion {
        status: status-approved,
        resolved-at: current-block,
        resolver: (some tx-sender)
      })
    )
    (var-set total-approved (+ (var-get total-approved) u1))
    (unwrap! (update-reviewer-stats (get reviewer suggestion) "approve") err-not-found)
    (ok true)
  )
)

(define-public (reject-suggestion (suggestion-id uint) (reason (string-ascii 500)))
  (let
    (
      (suggestion (unwrap! (map-get? suggestions { suggestion-id: suggestion-id }) err-not-found))
      (current-block stacks-block-height)
    )
    (asserts! (is-eq (get status suggestion) status-pending) err-invalid-status)
    (map-set suggestions
      { suggestion-id: suggestion-id }
      (merge suggestion {
        status: status-rejected,
        resolved-at: current-block,
        resolver: (some tx-sender)
      })
    )
    (var-set total-rejected (+ (var-get total-rejected) u1))
    (unwrap! (update-reviewer-stats (get reviewer suggestion) "reject") err-not-found)
    (ok true)
  )
)

(define-public (mark-implemented (suggestion-id uint))
  (let
    (
      (suggestion (unwrap! (map-get? suggestions { suggestion-id: suggestion-id }) err-not-found))
      (current-block stacks-block-height)
    )
    (asserts! (is-eq (get status suggestion) status-approved) err-invalid-status)
    (map-set suggestions
      { suggestion-id: suggestion-id }
      (merge suggestion { status: status-implemented })
    )
    (var-set total-implemented (+ (var-get total-implemented) u1))
    (unwrap! (update-reviewer-stats (get reviewer suggestion) "implement") err-not-found)
    (ok true)
  )
)

;; Read-Only Functions
(define-read-only (get-suggestion-details (suggestion-id uint))
  (ok (map-get? suggestions { suggestion-id: suggestion-id }))
)

(define-read-only (get-reviewer-stats (reviewer principal))
  (ok (map-get? reviewer-stats { reviewer: reviewer }))
)

(define-read-only (get-variable-history (file-path (string-ascii 200)) (variable-name (string-ascii 100)))
  (ok (map-get? variable-history { file-path: file-path, variable-name: variable-name }))
)

(define-read-only (get-total-suggestions)
  (ok (var-get suggestion-counter))
)

(define-read-only (get-approval-rate)
  (let
    (
      (total (var-get suggestion-counter))
      (approved (var-get total-approved))
    )
    (if (> total u0)
      (ok (/ (* approved u100) total))
      (ok u0)
    )
  )
)

(define-read-only (get-contract-stats)
  (ok {
    total-suggestions: (var-get suggestion-counter),
    total-approved: (var-get total-approved),
    total-rejected: (var-get total-rejected),
    total-implemented: (var-get total-implemented)
  })
)

