;; title: coming-soon-page-permanence-index
;; version: 1.0.0
;; summary: Tracks landing pages that have been 'launching soon' since 2019
;; description: Maintains registry of projects with perpetual coming soon status and calculates permanence indices

;; constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u200))
(define-constant err-not-found (err u201))
(define-constant err-already-exists (err u202))
(define-constant err-invalid-input (err u203))
(define-constant err-unauthorized (err u204))
(define-constant err-not-launched (err u205))

;; Permanence thresholds (in seconds)
(define-constant ancient-threshold u94608000) ;; 3 years
(define-constant veteran-threshold u63072000) ;; 2 years
(define-constant established-threshold u31536000) ;; 1 year
(define-constant recent-threshold u7776000) ;; 90 days

;; Index scoring constants
(define-constant index-ancient u95)
(define-constant index-veteran u80)
(define-constant index-established u60)
(define-constant index-recent u40)
(define-constant index-new u20)

;; Base year for tracking (2019)
(define-constant base-year u2019)

;; data vars
(define-data-var total-pages-tracked uint u0)
(define-data-var total-actually-launched uint u0)
(define-data-var total-vaporware uint u0)
(define-data-var tracking-enabled bool true)

;; data maps
;; Main landing page tracking
(define-map landing-pages
  { page-id: uint }
  {
    owner: principal,
    page-url: (string-ascii 200),
    initial-coming-soon-date: uint,
    last-update-date: uint,
    promised-launch-count: uint,
    actual-launch-date: uint,
    is-launched: bool,
    is-vaporware: bool,
    permanence-index: uint,
    total-updates: uint
  }
)

;; Page ownership tracking
(define-map page-owners
  { page-id: uint }
  { owner: principal }
)

;; Promised launch dates tracking
(define-map launch-promises
  { page-id: uint, promise-index: uint }
  {
    promised-date: uint,
    promise-timestamp: uint,
    description: (string-ascii 100)
  }
)

;; Update history tracking
(define-map update-history
  { page-id: uint, update-index: uint }
  {
    update-timestamp: uint,
    content-changed: bool,
    new-promise-added: bool
  }
)

;; Social activity metrics
(define-map social-metrics
  { page-id: uint }
  {
    tweet-count: uint,
    last-social-update: uint,
    hype-level: uint
  }
)

;; Vaporware hall of shame
(define-map vaporware-registry
  { page-id: uint }
  {
    declared-vaporware-date: uint,
    time-wasted: uint,
    broken-promises: uint
  }
)

;; public functions

;; Register a new coming soon page
(define-public (register-page
  (page-id uint)
  (page-url (string-ascii 200))
  (initial-date uint))
  (begin
    (asserts! (var-get tracking-enabled) (err u206))
    (asserts! (is-none (map-get? landing-pages { page-id: page-id })) err-already-exists)
    (asserts! (> initial-date u0) err-invalid-input)
    
    (map-set landing-pages
      { page-id: page-id }
      {
        owner: tx-sender,
        page-url: page-url,
        initial-coming-soon-date: initial-date,
        last-update-date: initial-date,
        promised-launch-count: u0,
        actual-launch-date: u0,
        is-launched: false,
        is-vaporware: false,
        permanence-index: u0,
        total-updates: u0
      }
    )
    
    (map-set page-owners { page-id: page-id } { owner: tx-sender })
    
    (map-set social-metrics
      { page-id: page-id }
      {
        tweet-count: u0,
        last-social-update: u0,
        hype-level: u0
      }
    )
    
    (var-set total-pages-tracked (+ (var-get total-pages-tracked) u1))
    (ok page-id)
  )
)

;; Add a promised launch date
(define-public (add-launch-promise
  (page-id uint)
  (promised-date uint)
  (description (string-ascii 100))
  (current-timestamp uint))
  (let
    (
      (page (unwrap! (map-get? landing-pages { page-id: page-id }) err-not-found))
      (owner-data (unwrap! (map-get? page-owners { page-id: page-id }) err-not-found))
      (new-promise-count (+ (get promised-launch-count page) u1))
    )
    (asserts! (is-eq tx-sender (get owner owner-data)) err-unauthorized)
    (asserts! (not (get is-launched page)) err-invalid-input)
    (asserts! (> promised-date current-timestamp) err-invalid-input)
    
    (map-set launch-promises
      { page-id: page-id, promise-index: new-promise-count }
      {
        promised-date: promised-date,
        promise-timestamp: current-timestamp,
        description: description
      }
    )
    
    (map-set landing-pages
      { page-id: page-id }
      (merge page {
        promised-launch-count: new-promise-count,
        last-update-date: current-timestamp
      })
    )
    
    (ok new-promise-count)
  )
)

;; Record page update
(define-public (record-update
  (page-id uint)
  (update-timestamp uint)
  (content-changed bool)
  (new-promise-added bool))
  (let
    (
      (page (unwrap! (map-get? landing-pages { page-id: page-id }) err-not-found))
      (owner-data (unwrap! (map-get? page-owners { page-id: page-id }) err-not-found))
      (new-update-count (+ (get total-updates page) u1))
    )
    (asserts! (is-eq tx-sender (get owner owner-data)) err-unauthorized)
    (asserts! (> update-timestamp (get last-update-date page)) err-invalid-input)
    
    (map-set update-history
      { page-id: page-id, update-index: new-update-count }
      {
        update-timestamp: update-timestamp,
        content-changed: content-changed,
        new-promise-added: new-promise-added
      }
    )
    
    (map-set landing-pages
      { page-id: page-id }
      (merge page {
        last-update-date: update-timestamp,
        total-updates: new-update-count
      })
    )
    
    (ok true)
  )
)

;; Update social media metrics
(define-public (update-social-metrics
  (page-id uint)
  (tweet-count uint)
  (update-timestamp uint)
  (hype-level uint))
  (let
    (
      (page (unwrap! (map-get? landing-pages { page-id: page-id }) err-not-found))
      (owner-data (unwrap! (map-get? page-owners { page-id: page-id }) err-not-found))
    )
    (asserts! (is-eq tx-sender (get owner owner-data)) err-unauthorized)
    (asserts! (<= hype-level u100) err-invalid-input)
    
    (map-set social-metrics
      { page-id: page-id }
      {
        tweet-count: tweet-count,
        last-social-update: update-timestamp,
        hype-level: hype-level
      }
    )
    
    (ok true)
  )
)

;; Calculate and update permanence index
(define-public (calculate-permanence-index
  (page-id uint)
  (current-timestamp uint))
  (let
    (
      (page (unwrap! (map-get? landing-pages { page-id: page-id }) err-not-found))
      (owner-data (unwrap! (map-get? page-owners { page-id: page-id }) err-not-found))
      (time-in-limbo (- current-timestamp (get initial-coming-soon-date page)))
      (base-index (calculate-base-index time-in-limbo))
      (promise-penalty (* (get promised-launch-count page) u5))
      (update-bonus (calculate-update-bonus (get total-updates page) time-in-limbo))
      (final-index (+ base-index promise-penalty))
    )
    (asserts! (is-eq tx-sender (get owner owner-data)) err-unauthorized)
    (asserts! (not (get is-launched page)) err-not-launched)
    
    (map-set landing-pages
      { page-id: page-id }
      (merge page {
        permanence-index: final-index
      })
    )
    
    (ok final-index)
  )
)

;; Mark page as actually launched
(define-public (mark-launched
  (page-id uint)
  (launch-date uint))
  (let
    (
      (page (unwrap! (map-get? landing-pages { page-id: page-id }) err-not-found))
      (owner-data (unwrap! (map-get? page-owners { page-id: page-id }) err-not-found))
    )
    (asserts! (is-eq tx-sender (get owner owner-data)) err-unauthorized)
    (asserts! (not (get is-launched page)) err-invalid-input)
    (asserts! (> launch-date (get initial-coming-soon-date page)) err-invalid-input)
    
    (map-set landing-pages
      { page-id: page-id }
      (merge page {
        is-launched: true,
        actual-launch-date: launch-date
      })
    )
    
    (var-set total-actually-launched (+ (var-get total-actually-launched) u1))
    (ok true)
  )
)

;; Declare page as vaporware
(define-public (declare-vaporware
  (page-id uint)
  (declaration-date uint))
  (let
    (
      (page (unwrap! (map-get? landing-pages { page-id: page-id }) err-not-found))
      (owner-data (unwrap! (map-get? page-owners { page-id: page-id }) err-not-found))
      (time-wasted (- declaration-date (get initial-coming-soon-date page)))
    )
    (asserts! (is-eq tx-sender (get owner owner-data)) err-unauthorized)
    (asserts! (not (get is-launched page)) err-invalid-input)
    (asserts! (not (get is-vaporware page)) err-already-exists)
    
    (map-set landing-pages
      { page-id: page-id }
      (merge page {
        is-vaporware: true
      })
    )
    
    (map-set vaporware-registry
      { page-id: page-id }
      {
        declared-vaporware-date: declaration-date,
        time-wasted: time-wasted,
        broken-promises: (get promised-launch-count page)
      }
    )
    
    (var-set total-vaporware (+ (var-get total-vaporware) u1))
    (ok true)
  )
)

;; Admin function to toggle tracking
(define-public (toggle-tracking)
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (var-set tracking-enabled (not (var-get tracking-enabled)))
    (ok (var-get tracking-enabled))
  )
)

;; read only functions

;; Get landing page details
(define-read-only (get-page (page-id uint))
  (map-get? landing-pages { page-id: page-id })
)

;; Get launch promise details
(define-read-only (get-launch-promise (page-id uint) (promise-index uint))
  (map-get? launch-promises { page-id: page-id, promise-index: promise-index })
)

;; Get update details
(define-read-only (get-update (page-id uint) (update-index uint))
  (map-get? update-history { page-id: page-id, update-index: update-index })
)

;; Get social metrics
(define-read-only (get-social-metrics (page-id uint))
  (map-get? social-metrics { page-id: page-id })
)

;; Get vaporware details
(define-read-only (get-vaporware-details (page-id uint))
  (map-get? vaporware-registry { page-id: page-id })
)

;; Get platform statistics
(define-read-only (get-platform-stats)
  {
    total-tracked: (var-get total-pages-tracked),
    actually-launched: (var-get total-actually-launched),
    total-vaporware: (var-get total-vaporware),
    still-waiting: (- (var-get total-pages-tracked) 
                     (+ (var-get total-actually-launched) (var-get total-vaporware))),
    tracking-enabled: (var-get tracking-enabled)
  }
)

;; Check if page exists
(define-read-only (page-exists (page-id uint))
  (is-some (map-get? landing-pages { page-id: page-id }))
)

;; Get permanence classification
(define-read-only (get-permanence-class (page-id uint))
  (let
    (
      (page (map-get? landing-pages { page-id: page-id }))
    )
    (match page
      page-data
        (let
          (
            (index (get permanence-index page-data))
          )
          (ok (if (>= index index-ancient)
                "ancient-vaporware"
                (if (>= index index-veteran)
                  "veteran-vaporware"
                  (if (>= index index-established)
                    "established-vaporware"
                    (if (>= index index-recent)
                      "recent-waiting"
                      "new-project"
                    )
                  )
                )
              ))
        )
      err-not-found
    )
  )
)

;; private functions

;; Calculate base permanence index from time
(define-private (calculate-base-index (time-in-limbo uint))
  (if (>= time-in-limbo ancient-threshold)
    index-ancient
    (if (>= time-in-limbo veteran-threshold)
      index-veteran
      (if (>= time-in-limbo established-threshold)
        index-established
        (if (>= time-in-limbo recent-threshold)
          index-recent
          index-new
        )
      )
    )
  )
)

;; Calculate bonus/penalty based on update frequency
(define-private (calculate-update-bonus (total-updates uint) (time-in-limbo uint))
  (let
    (
      (update-rate (if (> time-in-limbo u0)
                     (/ total-updates time-in-limbo)
                     u0))
    )
    (if (> update-rate u100)
      u5
      (if (> update-rate u50)
        u3
        u0
      )
    )
  )
)

;; Calculate time wasted score
(define-private (calculate-time-wasted (initial-date uint) (current-date uint))
  (- current-date initial-date)
)

