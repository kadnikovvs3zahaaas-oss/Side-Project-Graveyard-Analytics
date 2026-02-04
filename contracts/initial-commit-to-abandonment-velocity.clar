;; title: initial-commit-to-abandonment-velocity
;; version: 1.0.0
;; summary: Predicts project death based on README enthusiasm levels
;; description: Analyzes correlation between initial commit enthusiasm and project abandonment timelines

;; constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-exists (err u102))
(define-constant err-invalid-input (err u103))
(define-constant err-unauthorized (err u104))

;; Enthusiasm level thresholds
(define-constant enthusiasm-very-high u1000)
(define-constant enthusiasm-high u500)
(define-constant enthusiasm-medium u200)
(define-constant enthusiasm-low u50)

;; Velocity scoring constants
(define-constant velocity-critical u90)
(define-constant velocity-high u70)
(define-constant velocity-medium u50)
(define-constant velocity-low u30)

;; data vars
(define-data-var total-repos-tracked uint u0)
(define-data-var total-abandoned uint u0)
(define-data-var platform-active bool true)

;; data maps
;; Main repository tracking map
(define-map repositories
  { repo-id: uint }
  {
    owner: principal,
    repo-name: (string-ascii 100),
    initial-commit-timestamp: uint,
    last-commit-timestamp: uint,
    readme-word-count: uint,
    enthusiasm-score: uint,
    commit-frequency: uint,
    is-abandoned: bool,
    abandonment-timestamp: uint,
    velocity-score: uint
  }
)

;; Repository owner map for authorization
(define-map repo-owners
  { repo-id: uint }
  { owner: principal }
)

;; Commit activity tracking
(define-map commit-history
  { repo-id: uint, commit-index: uint }
  {
    commit-timestamp: uint,
    readme-updated: bool,
    files-changed: uint
  }
)

;; Abandonment predictions
(define-map abandonment-predictions
  { repo-id: uint }
  {
    predicted-abandonment-date: uint,
    confidence-score: uint,
    risk-level: (string-ascii 20)
  }
)

;; public functions

;; Register a new repository for tracking
(define-public (register-repository 
  (repo-id uint)
  (repo-name (string-ascii 100))
  (readme-word-count uint)
  (initial-timestamp uint))
  (let
    (
      (enthusiasm (calculate-enthusiasm-score readme-word-count))
    )
    (asserts! (var-get platform-active) (err u105))
    (asserts! (is-none (map-get? repositories { repo-id: repo-id })) err-already-exists)
    (asserts! (> readme-word-count u0) err-invalid-input)
    (asserts! (> initial-timestamp u0) err-invalid-input)
    
    (map-set repositories
      { repo-id: repo-id }
      {
        owner: tx-sender,
        repo-name: repo-name,
        initial-commit-timestamp: initial-timestamp,
        last-commit-timestamp: initial-timestamp,
        readme-word-count: readme-word-count,
        enthusiasm-score: enthusiasm,
        commit-frequency: u0,
        is-abandoned: false,
        abandonment-timestamp: u0,
        velocity-score: u0
      }
    )
    
    (map-set repo-owners { repo-id: repo-id } { owner: tx-sender })
    (var-set total-repos-tracked (+ (var-get total-repos-tracked) u1))
    (ok repo-id)
  )
)

;; Record a new commit for a repository
(define-public (record-commit
  (repo-id uint)
  (commit-timestamp uint)
  (readme-updated bool)
  (files-changed uint))
  (let
    (
      (repo (unwrap! (map-get? repositories { repo-id: repo-id }) err-not-found))
      (owner-data (unwrap! (map-get? repo-owners { repo-id: repo-id }) err-not-found))
      (new-frequency (+ (get commit-frequency repo) u1))
    )
    (asserts! (is-eq tx-sender (get owner owner-data)) err-unauthorized)
    (asserts! (> commit-timestamp (get last-commit-timestamp repo)) err-invalid-input)
    
    (map-set commit-history
      { repo-id: repo-id, commit-index: new-frequency }
      {
        commit-timestamp: commit-timestamp,
        readme-updated: readme-updated,
        files-changed: files-changed
      }
    )
    
    (map-set repositories
      { repo-id: repo-id }
      (merge repo {
        last-commit-timestamp: commit-timestamp,
        commit-frequency: new-frequency
      })
    )
    
    (ok true)
  )
)

;; Mark repository as abandoned
(define-public (mark-abandoned
  (repo-id uint)
  (abandonment-timestamp uint))
  (let
    (
      (repo (unwrap! (map-get? repositories { repo-id: repo-id }) err-not-found))
      (owner-data (unwrap! (map-get? repo-owners { repo-id: repo-id }) err-not-found))
      (velocity (calculate-velocity-score 
                  (get initial-commit-timestamp repo)
                  abandonment-timestamp
                  (get enthusiasm-score repo)))
    )
    (asserts! (is-eq tx-sender (get owner owner-data)) err-unauthorized)
    (asserts! (not (get is-abandoned repo)) err-invalid-input)
    
    (map-set repositories
      { repo-id: repo-id }
      (merge repo {
        is-abandoned: true,
        abandonment-timestamp: abandonment-timestamp,
        velocity-score: velocity
      })
    )
    
    (var-set total-abandoned (+ (var-get total-abandoned) u1))
    (ok velocity)
  )
)

;; Generate abandonment prediction
(define-public (generate-prediction
  (repo-id uint)
  (current-timestamp uint))
  (let
    (
      (repo (unwrap! (map-get? repositories { repo-id: repo-id }) err-not-found))
      (owner-data (unwrap! (map-get? repo-owners { repo-id: repo-id }) err-not-found))
      (time-since-last (- current-timestamp (get last-commit-timestamp repo)))
      (enthusiasm (get enthusiasm-score repo))
      (predicted-date (+ current-timestamp (* time-since-last u2)))
      (confidence (calculate-confidence enthusiasm (get commit-frequency repo)))
      (risk (determine-risk-level enthusiasm time-since-last))
    )
    (asserts! (is-eq tx-sender (get owner owner-data)) err-unauthorized)
    (asserts! (not (get is-abandoned repo)) err-invalid-input)
    
    (map-set abandonment-predictions
      { repo-id: repo-id }
      {
        predicted-abandonment-date: predicted-date,
        confidence-score: confidence,
        risk-level: risk
      }
    )
    
    (ok predicted-date)
  )
)

;; Admin function to toggle platform status
(define-public (toggle-platform-status)
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (var-set platform-active (not (var-get platform-active)))
    (ok (var-get platform-active))
  )
)

;; read only functions

;; Get repository details
(define-read-only (get-repository (repo-id uint))
  (map-get? repositories { repo-id: repo-id })
)

;; Get commit details
(define-read-only (get-commit (repo-id uint) (commit-index uint))
  (map-get? commit-history { repo-id: repo-id, commit-index: commit-index })
)

;; Get prediction
(define-read-only (get-prediction (repo-id uint))
  (map-get? abandonment-predictions { repo-id: repo-id })
)

;; Get platform statistics
(define-read-only (get-platform-stats)
  {
    total-tracked: (var-get total-repos-tracked),
    total-abandoned: (var-get total-abandoned),
    active: (var-get platform-active)
  }
)

;; Check if repository exists
(define-read-only (repository-exists (repo-id uint))
  (is-some (map-get? repositories { repo-id: repo-id }))
)

;; private functions

;; Calculate enthusiasm score based on README word count
(define-private (calculate-enthusiasm-score (word-count uint))
  (if (>= word-count enthusiasm-very-high)
    u100
    (if (>= word-count enthusiasm-high)
      u75
      (if (>= word-count enthusiasm-medium)
        u50
        (if (>= word-count enthusiasm-low)
          u25
          u10
        )
      )
    )
  )
)

;; Calculate abandonment velocity score
(define-private (calculate-velocity-score 
  (initial-timestamp uint)
  (abandonment-timestamp uint)
  (enthusiasm uint))
  (let
    (
      (time-diff (- abandonment-timestamp initial-timestamp))
      (base-score (if (< time-diff u86400) ;; Less than 1 day
                    velocity-critical
                    (if (< time-diff u604800) ;; Less than 1 week
                      velocity-high
                      (if (< time-diff u2592000) ;; Less than 30 days
                        velocity-medium
                        velocity-low
                      )
                    )
                  ))
    )
    ;; Adjust score based on enthusiasm
    (if (> enthusiasm u80)
      (+ base-score u10)
      (if (< enthusiasm u30)
        (- base-score u10)
        base-score
      )
    )
  )
)

;; Calculate confidence score for predictions
(define-private (calculate-confidence (enthusiasm uint) (commit-frequency uint))
  (let
    (
      (enthusiasm-factor (/ enthusiasm u2))
      (frequency-factor (if (> commit-frequency u10) u30 (if (> commit-frequency u5) u20 u10)))
    )
    (+ enthusiasm-factor frequency-factor)
  )
)

;; Determine risk level
(define-private (determine-risk-level (enthusiasm uint) (time-since-last uint))
  (if (and (< enthusiasm u30) (> time-since-last u2592000))
    "critical"
    (if (and (< enthusiasm u50) (> time-since-last u1296000))
      "high"
      (if (> time-since-last u604800)
        "medium"
        "low"
      )
    )
  )
)

