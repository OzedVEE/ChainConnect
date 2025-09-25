;; ChainConnect - Blockchain Social Network Smart Contract
;; A decentralized social network where reputation is tied to blockchain activity

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-unauthorized (err u102))
(define-constant err-invalid-input (err u103))
(define-constant err-already-exists (err u104))

;; Data Variables
(define-data-var next-post-id uint u1)
(define-data-var platform-fee uint u1000000) ;; 1 STX in microSTX

;; Data Maps
(define-map network-users 
  { user-address: principal }
  {
    handle: (string-ascii 50),
    profile-bio: (string-utf8 500),
    reputation-score: uint,
    posts-count: uint,
    connections-count: uint,
    connecting-count: uint,
    registered-at: uint,
    is-verified: bool
  }
)

(define-map user-posts
  { post-id: uint }
  {
    creator: principal,
    message: (string-utf8 2000),
    likes-count: uint,
    shares-count: uint,
    created-at: uint,
    tips-amount: uint,
    is-featured: bool
  }
)

(define-map user-connections
  { connector: principal, connected: principal }
  { connected-at: uint }
)

(define-map post-likes
  { post-id: uint, liker: principal }
  { liked-at: uint }
)

(define-map post-tips
  { post-id: uint, tipper: principal }
  { amount: uint, tipped-at: uint }
)

(define-map user-metrics
  { user-address: principal }
  {
    total-tips-received: uint,
    total-tips-sent: uint,
    stx-balance-metric: uint,
    blockchain-blocks-active: uint
  }
)

;; Helper Functions
(define-private (is-valid-handle (handle (string-ascii 50)))
  (and 
    (> (len handle) u2)
    (< (len handle) u51)
  )
)

(define-private (calculate-reputation-score (user principal))
  (let (
    (user-data (unwrap! (map-get? network-users { user-address: user }) u0))
    (metrics (default-to 
      { total-tips-received: u0, total-tips-sent: u0, stx-balance-metric: u0, blockchain-blocks-active: u0 }
      (map-get? user-metrics { user-address: user })
    ))
  )
  (+
    ;; Base score from posts and social activity
    (* (get posts-count user-data) u10)
    (* (get connections-count user-data) u5)
    ;; Tips received add to reputation
    (/ (get total-tips-received metrics) u1000000)
    ;; STX balance contributes to reputation
    (/ (get stx-balance-metric metrics) u10000000)
    ;; Time on platform bonus
    (/ (get blockchain-blocks-active metrics) u1000)
  ))
)

;; Public Functions

;; Join ChainConnect
(define-public (register-user (handle (string-ascii 50)) (profile-bio (string-utf8 500)))
  (let (
    (current-block burn-block-height)
  )
    (asserts! (is-valid-handle handle) err-invalid-input)
    (asserts! (is-none (map-get? network-users { user-address: tx-sender })) err-already-exists)
    
    (map-set network-users 
      { user-address: tx-sender }
      {
        handle: handle,
        profile-bio: profile-bio,
        reputation-score: u0,
        posts-count: u0,
        connections-count: u0,
        connecting-count: u0,
        registered-at: current-block,
        is-verified: false
      }
    )
    
    (map-set user-metrics
      { user-address: tx-sender }
      {
        total-tips-received: u0,
        total-tips-sent: u0,
        stx-balance-metric: (stx-get-balance tx-sender),
        blockchain-blocks-active: u0
      }
    )
    
    (ok true)
  )
)

;; Create a new post
(define-public (create-post (message (string-utf8 2000)))
  (let (
    (post-id (var-get next-post-id))
    (current-block burn-block-height)
    (user-data (unwrap! (map-get? network-users { user-address: tx-sender }) err-not-found))
  )
    (asserts! (> (len message) u0) err-invalid-input)
    (asserts! (<= (len message) u2000) err-invalid-input)
    
    ;; Create the post
    (map-set user-posts
      { post-id: post-id }
      {
        creator: tx-sender,
        message: message,
        likes-count: u0,
        shares-count: u0,
        created-at: current-block,
        tips-amount: u0,
        is-featured: false
      }
    )
    
    ;; Update user post count
    (map-set network-users
      { user-address: tx-sender }
      (merge user-data { posts-count: (+ (get posts-count user-data) u1) })
    )
    
    ;; Increment post ID counter
    (var-set next-post-id (+ post-id u1))
    
    ;; Update reputation score
    (try! (update-reputation-score tx-sender))
    
    (ok post-id)
  )
)

;; Connect with another user
(define-public (connect-user (user-to-connect principal))
  (let (
    (connector-data (unwrap! (map-get? network-users { user-address: tx-sender }) err-not-found))
    (connected-data (unwrap! (map-get? network-users { user-address: user-to-connect }) err-not-found))
    (current-block burn-block-height)
  )
    (asserts! (not (is-eq tx-sender user-to-connect)) err-invalid-input)
    (asserts! (is-none (map-get? user-connections { connector: tx-sender, connected: user-to-connect })) err-already-exists)
    
    ;; Create connection relationship
    (map-set user-connections
      { connector: tx-sender, connected: user-to-connect }
      { connected-at: current-block }
    )
    
    ;; Update connector's connecting count
    (map-set network-users
      { user-address: tx-sender }
      (merge connector-data { connecting-count: (+ (get connecting-count connector-data) u1) })
    )
    
    ;; Update connected user's connections count
    (map-set network-users
      { user-address: user-to-connect }
      (merge connected-data { connections-count: (+ (get connections-count connected-data) u1) })
    )
    
    ;; Update reputation scores
    (try! (update-reputation-score tx-sender))
    (try! (update-reputation-score user-to-connect))
    
    (ok true)
  )
)

;; Like a post
(define-public (like-post (post-id uint))
  (let (
    (post-data (unwrap! (map-get? user-posts { post-id: post-id }) err-not-found))
    (current-block burn-block-height)
  )
    (asserts! (is-some (map-get? network-users { user-address: tx-sender })) err-unauthorized)
    (asserts! (is-none (map-get? post-likes { post-id: post-id, liker: tx-sender })) err-already-exists)
    
    ;; Create like record
    (map-set post-likes
      { post-id: post-id, liker: tx-sender }
      { liked-at: current-block }
    )
    
    ;; Update post like count
    (map-set user-posts
      { post-id: post-id }
      (merge post-data { likes-count: (+ (get likes-count post-data) u1) })
    )
    
    ;; Update creator's reputation
    (try! (update-reputation-score (get creator post-data)))
    
    (ok true)
  )
)

;; Send tips to a post creator
(define-public (tip-post (post-id uint) (amount uint))
  (let (
    (post-data (unwrap! (map-get? user-posts { post-id: post-id }) err-not-found))
    (creator (get creator post-data))
    (current-block burn-block-height)
    (tipper-metrics (default-to 
      { total-tips-received: u0, total-tips-sent: u0, stx-balance-metric: u0, blockchain-blocks-active: u0 }
      (map-get? user-metrics { user-address: tx-sender })
    ))
    (creator-metrics (default-to 
      { total-tips-received: u0, total-tips-sent: u0, stx-balance-metric: u0, blockchain-blocks-active: u0 }
      (map-get? user-metrics { user-address: creator })
    ))
  )
    (asserts! (> amount u0) err-invalid-input)
    (asserts! (not (is-eq tx-sender creator)) err-invalid-input)
    
    ;; Transfer STX to creator
    (try! (stx-transfer? amount tx-sender creator))
    
    ;; Record the tip transfer
    (map-set post-tips
      { post-id: post-id, tipper: tx-sender }
      { amount: amount, tipped-at: current-block }
    )
    
    ;; Update post tips amount
    (map-set user-posts
      { post-id: post-id }
      (merge post-data { tips-amount: (+ (get tips-amount post-data) amount) })
    )
    
    ;; Update tipper metrics
    (map-set user-metrics
      { user-address: tx-sender }
      (merge tipper-metrics { total-tips-sent: (+ (get total-tips-sent tipper-metrics) amount) })
    )
    
    ;; Update creator metrics
    (map-set user-metrics
      { user-address: creator }
      (merge creator-metrics { total-tips-received: (+ (get total-tips-received creator-metrics) amount) })
    )
    
    ;; Update reputation scores
    (try! (update-reputation-score tx-sender))
    (try! (update-reputation-score creator))
    
    (ok true)
  )
)

;; Update user reputation score
(define-private (update-reputation-score (user principal))
  (let (
    (user-data (unwrap! (map-get? network-users { user-address: user }) (err u0)))
    (new-score (calculate-reputation-score user))
  )
    (map-set network-users
      { user-address: user }
      (merge user-data { reputation-score: new-score })
    )
    (ok new-score)
  )
)

;; Read-only functions

;; Get user profile
(define-read-only (get-user-profile (user principal))
  (map-get? network-users { user-address: user })
)

;; Get post details
(define-read-only (get-post (post-id uint))
  (map-get? user-posts { post-id: post-id })
)

;; Check if user connects with another user
(define-read-only (is-connected (connector principal) (connected principal))
  (is-some (map-get? user-connections { connector: connector, connected: connected }))
)

;; Get user metrics
(define-read-only (get-user-metrics (user principal))
  (map-get? user-metrics { user-address: user })
)

;; Check if user liked a post
(define-read-only (has-liked-post (post-id uint) (user principal))
  (is-some (map-get? post-likes { post-id: post-id, liker: user }))
)

;; Get current post ID counter
(define-read-only (get-next-post-id)
  (var-get next-post-id))