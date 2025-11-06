;; title: doomscroll-feedback-loop-detector
;; version: 1.0.0
;; summary: Detects when "just checking" morphs into hours-long browsing sessions
;; description: Tracks user session data and browsing patterns to identify 
;; transition points from intentional use to compulsive doomscrolling behavior.
;; Records immutable data on-chain for behavioral analysis and awareness.

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-invalid-session (err u101))
(define-constant err-session-not-found (err u102))
(define-constant err-invalid-duration (err u103))
(define-constant err-unauthorized (err u104))

;; Severity thresholds (in minutes)
(define-constant low-severity-threshold u30)
(define-constant medium-severity-threshold u90)
(define-constant high-severity-threshold u180)

;; Data Variables
(define-data-var total-sessions uint u0)
(define-data-var total-doomscroll-incidents uint u0)
(define-data-var session-counter uint u0)

;; Data Maps

;; Stores individual browsing session data
(define-map sessions
  { session-id: uint }
  {
    user: principal,
    platform: (string-ascii 50),
    intended-duration: uint,
    actual-duration: uint,
    is-doomscroll: bool,
    severity-level: uint,
    timestamp: uint,
    check-count: uint
  }
)

;; Tracks user statistics
(define-map user-stats
  { user: principal }
  {
    total-sessions: uint,
    total-doomscrolls: uint,
    total-intended-minutes: uint,
    total-actual-minutes: uint,
    highest-severity: uint,
    last-session-id: uint
  }
)

;; Platform-specific doomscroll data
(define-map platform-stats
  { platform: (string-ascii 50) }
  {
    total-sessions: uint,
    total-doomscrolls: uint,
    average-overage: uint,
    worst-session-id: uint
  }
)

;; Session patterns - tracks "just checking" frequency
(define-map daily-check-patterns
  { user: principal, day: uint }
  { check-count: uint, total-duration: uint }
)

;; Public Functions

;; Record a new browsing session
(define-public (record-session
  (platform (string-ascii 50))
  (intended-duration uint)
  (actual-duration uint)
  (check-count uint))
  (let
    (
      (session-id (+ (var-get session-counter) u1))
      (caller tx-sender)
      (is-doomscroll (> actual-duration (* intended-duration u2)))
      (severity (calculate-severity intended-duration actual-duration))
      (current-time stacks-block-height)
    )
    ;; Validate inputs
    (asserts! (> actual-duration u0) err-invalid-duration)
    (asserts! (> intended-duration u0) err-invalid-duration)
    
    ;; Store session data
    (map-set sessions
      { session-id: session-id }
      {
        user: caller,
        platform: platform,
        intended-duration: intended-duration,
        actual-duration: actual-duration,
        is-doomscroll: is-doomscroll,
        severity-level: severity,
        timestamp: current-time,
        check-count: check-count
      }
    )
    
    ;; Update counters
    (var-set session-counter session-id)
    (var-set total-sessions (+ (var-get total-sessions) u1))
    (if is-doomscroll
      (var-set total-doomscroll-incidents (+ (var-get total-doomscroll-incidents) u1))
      true
    )
    
    ;; Update user stats
    (update-user-stats caller session-id intended-duration actual-duration is-doomscroll severity)
    
    ;; Update platform stats
    (update-platform-stats platform session-id actual-duration intended-duration is-doomscroll)
    
    ;; Update daily patterns
    (update-daily-pattern caller current-time actual-duration check-count)
    
    (ok session-id)
  )
)

;; Update session with additional check
(define-public (add-additional-check (session-id uint) (extra-minutes uint))
  (let
    (
      (session (unwrap! (map-get? sessions { session-id: session-id }) err-session-not-found))
      (caller tx-sender)
    )
    ;; Verify session belongs to caller
    (asserts! (is-eq caller (get user session)) err-unauthorized)
    
    ;; Update session with extended duration
    (map-set sessions
      { session-id: session-id }
      (merge session {
        actual-duration: (+ (get actual-duration session) extra-minutes),
        check-count: (+ (get check-count session) u1),
        is-doomscroll: true
      })
    )
    
    (ok true)
  )
)

;; Mark a session as intentional (user disputes doomscroll classification)
(define-public (dispute-doomscroll-classification (session-id uint))
  (let
    (
      (session (unwrap! (map-get? sessions { session-id: session-id }) err-session-not-found))
      (caller tx-sender)
    )
    (asserts! (is-eq caller (get user session)) err-unauthorized)
    
    (map-set sessions
      { session-id: session-id }
      (merge session { is-doomscroll: false })
    )
    
    (ok true)
  )
)

;; Read-Only Functions

;; Get session details
(define-read-only (get-session (session-id uint))
  (ok (map-get? sessions { session-id: session-id }))
)

;; Get user statistics
(define-read-only (get-user-stats (user principal))
  (ok (map-get? user-stats { user: user }))
)

;; Get platform statistics
(define-read-only (get-platform-stats (platform (string-ascii 50)))
  (ok (map-get? platform-stats { platform: platform }))
)

;; Get daily check pattern
(define-read-only (get-daily-pattern (user principal) (day uint))
  (ok (map-get? daily-check-patterns { user: user, day: day }))
)

;; Calculate doomscroll ratio for a user
(define-read-only (get-user-doomscroll-ratio (user principal))
  (match (map-get? user-stats { user: user })
    stats
      (if (> (get total-sessions stats) u0)
        (ok (/ (* (get total-doomscrolls stats) u100) (get total-sessions stats)))
        (ok u0)
      )
    (ok u0)
  )
)

;; Get global statistics
(define-read-only (get-global-stats)
  (ok {
    total-sessions: (var-get total-sessions),
    total-doomscrolls: (var-get total-doomscroll-incidents),
    global-ratio: (if (> (var-get total-sessions) u0)
                    (/ (* (var-get total-doomscroll-incidents) u100) (var-get total-sessions))
                    u0)
  })
)

;; Check if session qualifies as doomscroll
(define-read-only (is-doomscroll-session (intended uint) (actual uint))
  (ok (> actual (* intended u2)))
)

;; Private Functions

;; Calculate severity level based on time overage
(define-private (calculate-severity (intended uint) (actual uint))
  (let
    ((overage (- actual intended)))
    (if (>= overage high-severity-threshold)
      u3  ;; High severity
      (if (>= overage medium-severity-threshold)
        u2  ;; Medium severity
        (if (>= overage low-severity-threshold)
          u1  ;; Low severity
          u0  ;; No severity
        )
      )
    )
  )
)

;; Update user statistics
(define-private (update-user-stats 
  (user principal)
  (session-id uint)
  (intended uint)
  (actual uint)
  (is-doomscroll bool)
  (severity uint))
  (let
    (
      (current-stats (default-to
        { total-sessions: u0, total-doomscrolls: u0, total-intended-minutes: u0,
          total-actual-minutes: u0, highest-severity: u0, last-session-id: u0 }
        (map-get? user-stats { user: user })
      ))
    )
    (map-set user-stats
      { user: user }
      {
        total-sessions: (+ (get total-sessions current-stats) u1),
        total-doomscrolls: (if is-doomscroll
                             (+ (get total-doomscrolls current-stats) u1)
                             (get total-doomscrolls current-stats)),
        total-intended-minutes: (+ (get total-intended-minutes current-stats) intended),
        total-actual-minutes: (+ (get total-actual-minutes current-stats) actual),
        highest-severity: (if (> severity (get highest-severity current-stats))
                            severity
                            (get highest-severity current-stats)),
        last-session-id: session-id
      }
    )
    true
  )
)

;; Update platform statistics
(define-private (update-platform-stats
  (platform (string-ascii 50))
  (session-id uint)
  (actual uint)
  (intended uint)
  (is-doomscroll bool))
  (let
    (
      (current-stats (default-to
        { total-sessions: u0, total-doomscrolls: u0, average-overage: u0, worst-session-id: u0 }
        (map-get? platform-stats { platform: platform })
      ))
      (overage (if (> actual intended) (- actual intended) u0))
    )
    (map-set platform-stats
      { platform: platform }
      {
        total-sessions: (+ (get total-sessions current-stats) u1),
        total-doomscrolls: (if is-doomscroll
                             (+ (get total-doomscrolls current-stats) u1)
                             (get total-doomscrolls current-stats)),
        average-overage: (/ (+ (* (get average-overage current-stats) (get total-sessions current-stats)) overage)
                           (+ (get total-sessions current-stats) u1)),
        worst-session-id: (if (> overage (get average-overage current-stats))
                            session-id
                            (get worst-session-id current-stats))
      }
    )
    true
  )
)

;; Update daily check pattern
(define-private (update-daily-pattern
  (user principal)
  (timestamp uint)
  (duration uint)
  (check-count uint))
  (let
    (
      (day (/ timestamp u144))  ;; Approximate day (144 blocks/day)
      (current-pattern (default-to
        { check-count: u0, total-duration: u0 }
        (map-get? daily-check-patterns { user: user, day: day })
      ))
    )
    (map-set daily-check-patterns
      { user: user, day: day }
      {
        check-count: (+ (get check-count current-pattern) check-count),
        total-duration: (+ (get total-duration current-pattern) duration)
      }
    )
    true
  )
)

