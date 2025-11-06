;; title: productivity-app-overhead-ratio
;; version: 1.0.0
;; summary: Quantifies management time vs. actual doing time
;; description: Monitors time spent in productivity applications and tracks
;; actual productive output versus management overhead. Calculates ratios to
;; determine whether productivity tools are helping or hindering real work.

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u200))
(define-constant err-invalid-time (err u201))
(define-constant err-activity-not-found (err u202))
(define-constant err-unauthorized (err u203))
(define-constant err-invalid-tool (err u204))

;; Overhead ratio thresholds (percentage)
(define-constant healthy-ratio u20)      ;; 20% overhead is acceptable
(define-constant warning-ratio u50)      ;; 50% overhead is concerning
(define-constant critical-ratio u80)     ;; 80% overhead is problematic

;; Data Variables
(define-data-var total-activities uint u0)
(define-data-var activity-counter uint u0)
(define-data-var global-management-time uint u0)
(define-data-var global-productive-time uint u0)

;; Data Maps

;; Stores individual productivity activity records
(define-map activities
  { activity-id: uint }
  {
    user: principal,
    tool-name: (string-ascii 50),
    management-time: uint,
    productive-time: uint,
    overhead-ratio: uint,
    context-switches: uint,
    timestamp: uint,
    efficiency-score: uint
  }
)

;; User productivity statistics
(define-map user-productivity
  { user: principal }
  {
    total-activities: uint,
    total-management-time: uint,
    total-productive-time: uint,
    average-overhead: uint,
    best-tool: (string-ascii 50),
    worst-tool: (string-ascii 50),
    total-context-switches: uint
  }
)

;; Tool-specific metrics
(define-map tool-metrics
  { tool-name: (string-ascii 50) }
  {
    usage-count: uint,
    total-management-time: uint,
    total-productive-time: uint,
    average-overhead: uint,
    user-count: uint,
    efficiency-rating: uint
  }
)

;; Tool stack analysis - tracks multiple tools used together
(define-map tool-combinations
  { user: principal, primary-tool: (string-ascii 50), secondary-tool: (string-ascii 50) }
  { combined-overhead: uint, usage-count: uint }
)

;; Weekly productivity trends
(define-map weekly-trends
  { user: principal, week: uint }
  {
    management-time: uint,
    productive-time: uint,
    efficiency-change: int
  }
)

;; Public Functions

;; Record a productivity activity session
(define-public (record-activity
  (tool-name (string-ascii 50))
  (management-time uint)
  (productive-time uint)
  (context-switches uint))
  (let
    (
      (activity-id (+ (var-get activity-counter) u1))
      (caller tx-sender)
      (total-time (+ management-time productive-time))
      (overhead-ratio (calculate-overhead-ratio management-time productive-time))
      (efficiency (calculate-efficiency-score overhead-ratio context-switches))
      (current-time stacks-block-height)
    )
    ;; Validate inputs
    (asserts! (> total-time u0) err-invalid-time)
    
    ;; Store activity data
    (map-set activities
      { activity-id: activity-id }
      {
        user: caller,
        tool-name: tool-name,
        management-time: management-time,
        productive-time: productive-time,
        overhead-ratio: overhead-ratio,
        context-switches: context-switches,
        timestamp: current-time,
        efficiency-score: efficiency
      }
    )
    
    ;; Update counters
    (var-set activity-counter activity-id)
    (var-set total-activities (+ (var-get total-activities) u1))
    (var-set global-management-time (+ (var-get global-management-time) management-time))
    (var-set global-productive-time (+ (var-get global-productive-time) productive-time))
    
    ;; Update user productivity stats
    (update-user-productivity caller tool-name management-time productive-time overhead-ratio context-switches)
    
    ;; Update tool metrics
    (update-tool-metrics tool-name management-time productive-time overhead-ratio)
    
    ;; Update weekly trends
    (update-weekly-trend caller current-time management-time productive-time)
    
    (ok activity-id)
  )
)

;; Record tool combination usage
(define-public (record-tool-combination
  (primary-tool (string-ascii 50))
  (secondary-tool (string-ascii 50))
  (combined-overhead uint))
  (let
    (
      (caller tx-sender)
      (current-combo (default-to
        { combined-overhead: u0, usage-count: u0 }
        (map-get? tool-combinations { user: caller, primary-tool: primary-tool, secondary-tool: secondary-tool })
      ))
    )
    (map-set tool-combinations
      { user: caller, primary-tool: primary-tool, secondary-tool: secondary-tool }
      {
        combined-overhead: combined-overhead,
        usage-count: (+ (get usage-count current-combo) u1)
      }
    )
    (ok true)
  )
)

;; Update activity with additional management time (captures tool configuration)
(define-public (add-management-overhead (activity-id uint) (extra-minutes uint))
  (let
    (
      (activity (unwrap! (map-get? activities { activity-id: activity-id }) err-activity-not-found))
      (caller tx-sender)
      (new-management (+ (get management-time activity) extra-minutes))
      (new-overhead (calculate-overhead-ratio new-management (get productive-time activity)))
    )
    (asserts! (is-eq caller (get user activity)) err-unauthorized)
    
    (map-set activities
      { activity-id: activity-id }
      (merge activity {
        management-time: new-management,
        overhead-ratio: new-overhead
      })
    )
    
    (ok true)
  )
)

;; Read-Only Functions

;; Get activity details
(define-read-only (get-activity (activity-id uint))
  (ok (map-get? activities { activity-id: activity-id }))
)

;; Get user productivity stats
(define-read-only (get-user-productivity (user principal))
  (ok (map-get? user-productivity { user: user }))
)

;; Get tool metrics
(define-read-only (get-tool-metrics (tool-name (string-ascii 50)))
  (ok (map-get? tool-metrics { tool-name: tool-name }))
)

;; Get tool combination data
(define-read-only (get-tool-combination
  (user principal)
  (primary-tool (string-ascii 50))
  (secondary-tool (string-ascii 50)))
  (ok (map-get? tool-combinations { user: user, primary-tool: primary-tool, secondary-tool: secondary-tool }))
)

;; Get weekly trend
(define-read-only (get-weekly-trend (user principal) (week uint))
  (ok (map-get? weekly-trends { user: user, week: week }))
)

;; Calculate current overhead ratio for a user
(define-read-only (get-user-overhead-ratio (user principal))
  (match (map-get? user-productivity { user: user })
    stats
      (ok (get average-overhead stats))
    (ok u0)
  )
)

;; Get global productivity statistics
(define-read-only (get-global-stats)
  (let
    (
      (total-management (var-get global-management-time))
      (total-productive (var-get global-productive-time))
    )
    (ok {
      total-activities: (var-get total-activities),
      global-management-time: total-management,
      global-productive-time: total-productive,
      global-overhead-ratio: (if (> total-productive u0)
                               (/ (* total-management u100) total-productive)
                               u0)
    })
  )
)

;; Assess if overhead is healthy
(define-read-only (assess-overhead-health (overhead-ratio uint))
  (ok
    (if (<= overhead-ratio healthy-ratio)
      "healthy"
      (if (<= overhead-ratio warning-ratio)
        "warning"
        (if (<= overhead-ratio critical-ratio)
          "critical"
          "severe"
        )
      )
    )
  )
)

;; Compare two tools efficiency
(define-read-only (compare-tools (tool1 (string-ascii 50)) (tool2 (string-ascii 50)))
  (let
    (
      (metrics1 (map-get? tool-metrics { tool-name: tool1 }))
      (metrics2 (map-get? tool-metrics { tool-name: tool2 }))
    )
    (match metrics1
      m1
        (match metrics2
          m2
            (ok {
              tool1-overhead: (get average-overhead m1),
              tool2-overhead: (get average-overhead m2),
              better-tool: (if (< (get average-overhead m1) (get average-overhead m2))
                            tool1
                            tool2)
            })
          (ok { tool1-overhead: (get average-overhead m1), tool2-overhead: u0, better-tool: tool1 })
        )
      (ok { tool1-overhead: u0, tool2-overhead: u0, better-tool: "none" })
    )
  )
)

;; Get productivity score (100 - overhead-ratio)
(define-read-only (get-productivity-score (user principal))
  (match (map-get? user-productivity { user: user })
    stats
      (let ((overhead (get average-overhead stats)))
        (ok (if (>= u100 overhead)
              (- u100 overhead)
              u0))
      )
    (ok u0)
  )
)

;; Private Functions

;; Calculate overhead ratio as percentage
(define-private (calculate-overhead-ratio (management uint) (productive uint))
  (if (> productive u0)
    (/ (* management u100) productive)
    u100  ;; If no productive time, overhead is 100%
  )
)

;; Calculate efficiency score (lower is better)
(define-private (calculate-efficiency-score (overhead-ratio uint) (context-switches uint))
  (let
    ((base-inefficiency overhead-ratio)
     (switch-penalty (* context-switches u5)))  ;; Each switch adds 5% penalty
    (+ base-inefficiency switch-penalty)
  )
)

;; Update user productivity statistics
(define-private (update-user-productivity
  (user principal)
  (tool-name (string-ascii 50))
  (management uint)
  (productive uint)
  (overhead uint)
  (switches uint))
  (let
    (
      (current-stats (default-to
        { total-activities: u0, total-management-time: u0, total-productive-time: u0,
          average-overhead: u0, best-tool: "", worst-tool: "", total-context-switches: u0 }
        (map-get? user-productivity { user: user })
      ))
      (new-activities (+ (get total-activities current-stats) u1))
      (new-mgmt (+ (get total-management-time current-stats) management))
      (new-prod (+ (get total-productive-time current-stats) productive))
    )
    (map-set user-productivity
      { user: user }
      {
        total-activities: new-activities,
        total-management-time: new-mgmt,
        total-productive-time: new-prod,
        average-overhead: (calculate-overhead-ratio new-mgmt new-prod),
        best-tool: (if (< overhead (get average-overhead current-stats))
                     tool-name
                     (get best-tool current-stats)),
        worst-tool: (if (> overhead (get average-overhead current-stats))
                      tool-name
                      (get worst-tool current-stats)),
        total-context-switches: (+ (get total-context-switches current-stats) switches)
      }
    )
    true
  )
)

;; Update tool metrics
(define-private (update-tool-metrics
  (tool-name (string-ascii 50))
  (management uint)
  (productive uint)
  (overhead uint))
  (let
    (
      (current-metrics (default-to
        { usage-count: u0, total-management-time: u0, total-productive-time: u0,
          average-overhead: u0, user-count: u0, efficiency-rating: u0 }
        (map-get? tool-metrics { tool-name: tool-name })
      ))
      (new-usage (+ (get usage-count current-metrics) u1))
      (new-mgmt (+ (get total-management-time current-metrics) management))
      (new-prod (+ (get total-productive-time current-metrics) productive))
    )
    (map-set tool-metrics
      { tool-name: tool-name }
      {
        usage-count: new-usage,
        total-management-time: new-mgmt,
        total-productive-time: new-prod,
        average-overhead: (calculate-overhead-ratio new-mgmt new-prod),
        user-count: (get user-count current-metrics),  ;; Would need separate tracking
        efficiency-rating: (if (< overhead warning-ratio) u5 u3)  ;; Simple rating
      }
    )
    true
  )
)

;; Update weekly productivity trend
(define-private (update-weekly-trend
  (user principal)
  (timestamp uint)
  (management uint)
  (productive uint))
  (let
    (
      (week (/ timestamp u1008))  ;; Approximate week (144 blocks/day * 7)
      (current-trend (default-to
        { management-time: u0, productive-time: u0, efficiency-change: 0 }
        (map-get? weekly-trends { user: user, week: week })
      ))
    )
    (map-set weekly-trends
      { user: user, week: week }
      {
        management-time: (+ (get management-time current-trend) management),
        productive-time: (+ (get productive-time current-trend) productive),
        efficiency-change: 0  ;; Would need previous week comparison
      }
    )
    true
  )
)

