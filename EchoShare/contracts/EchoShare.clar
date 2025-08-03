;; EchoShare - A decentralized message sharing and echoing platform
;; Contract for Stacks blockchain

;; Constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-NOT-AUTHORIZED (err u401))
(define-constant ERR-MESSAGE-NOT-FOUND (err u404))
(define-constant ERR-INVALID-MESSAGE (err u400))
(define-constant ERR-ALREADY-ECHOED (err u409))
(define-constant ERR-SELF-ECHO (err u403))
(define-constant MAX-MESSAGE-LENGTH u280)

;; Data Variables
(define-data-var message-counter uint u0)
(define-data-var platform-fee uint u1000) ;; 0.001 STX in microSTX

;; Data Maps
(define-map messages
  { message-id: uint }
  {
    author: principal,
    content: (string-ascii 280),
    timestamp: uint,
    echo-count: uint,
    tip-amount: uint
  }
)

(define-map user-profiles
  { user: principal }
  {
    message-count: uint,
    echo-count: uint,
    reputation: uint,
    total-tips-received: uint
  }
)

(define-map echoes
  { message-id: uint, user: principal }
  { timestamp: uint }
)

(define-map user-echoes
  { user: principal, echo-index: uint }
  { message-id: uint, timestamp: uint }
)

(define-map user-echo-counters
  { user: principal }
  { count: uint }
)

;; Public Functions

;; Share a new message
(define-public (share-message (content (string-ascii 280)))
  (let
    (
      (message-id (+ (var-get message-counter) u1))
      (current-block-height stacks-block-height)
    )
    (asserts! (> (len content) u0) ERR-INVALID-MESSAGE)
    (asserts! (<= (len content) MAX-MESSAGE-LENGTH) ERR-INVALID-MESSAGE)
    
    ;; Create message
    (map-set messages
      { message-id: message-id }
      {
        author: tx-sender,
        content: content,
        timestamp: current-block-height,
        echo-count: u0,
        tip-amount: u0
      }
    )
    
    ;; Update user profile
    (update-user-message-count tx-sender)
    
    ;; Update counter
    (var-set message-counter message-id)
    
    (ok message-id)
  )
)

;; Echo (reshare) an existing message
(define-public (echo-message (message-id uint))
  (let
    (
      (message-data (unwrap! (map-get? messages { message-id: message-id }) ERR-MESSAGE-NOT-FOUND))
      (message-author (get author message-data))
      (current-echo-count (get echo-count message-data))
      (user-echo-count (default-to u0 (get count (map-get? user-echo-counters { user: tx-sender }))))
    )
    ;; Check if message exists and user hasn't already echoed
    (asserts! (is-none (map-get? echoes { message-id: message-id, user: tx-sender })) ERR-ALREADY-ECHOED)
    (asserts! (not (is-eq tx-sender message-author)) ERR-SELF-ECHO)
    
    ;; Record the echo
    (map-set echoes
      { message-id: message-id, user: tx-sender }
      { timestamp: stacks-block-height }
    )
    
    ;; Add to user's echo list
    (map-set user-echoes
      { user: tx-sender, echo-index: user-echo-count }
      { message-id: message-id, timestamp: stacks-block-height }
    )
    
    ;; Update user echo counter
    (map-set user-echo-counters
      { user: tx-sender }
      { count: (+ user-echo-count u1) }
    )
    
    ;; Update message echo count
    (map-set messages
      { message-id: message-id }
      (merge message-data { echo-count: (+ current-echo-count u1) })
    )
    
    ;; Update user profiles
    (update-user-echo-count tx-sender)
    (update-author-reputation message-author)
    
    (ok true)
  )
)

;; Tip a message author
(define-public (tip-message (message-id uint) (amount uint))
  (let
    (
      (message-data (unwrap! (map-get? messages { message-id: message-id }) ERR-MESSAGE-NOT-FOUND))
      (message-author (get author message-data))
      (current-tip-amount (get tip-amount message-data))
      (platform-fee-amount (/ (* amount (var-get platform-fee)) u1000000))
      (author-amount (- amount platform-fee-amount))
    )
    (asserts! (> amount u0) ERR-INVALID-MESSAGE)
    (asserts! (not (is-eq tx-sender message-author)) ERR-SELF-ECHO)
    
    ;; Transfer tip to author
    (try! (stx-transfer? author-amount tx-sender message-author))
    
    ;; Transfer platform fee to contract owner
    (try! (stx-transfer? platform-fee-amount tx-sender CONTRACT-OWNER))
    
    ;; Update message tip amount
    (map-set messages
      { message-id: message-id }
      (merge message-data { tip-amount: (+ current-tip-amount amount) })
    )
    
    ;; Update author's total tips received
    (update-user-tips-received message-author amount)
    
    (ok true)
  )
)

;; Read-only Functions

;; Get message by ID
(define-read-only (get-message (message-id uint))
  (map-get? messages { message-id: message-id })
)

;; Get user profile
(define-read-only (get-user-profile (user principal))
  (default-to
    { message-count: u0, echo-count: u0, reputation: u0, total-tips-received: u0 }
    (map-get? user-profiles { user: user })
  )
)

;; Check if user has echoed a message
(define-read-only (has-echoed (message-id uint) (user principal))
  (is-some (map-get? echoes { message-id: message-id, user: user }))
)

;; Get user's echo by index
(define-read-only (get-user-echo (user principal) (echo-index uint))
  (map-get? user-echoes { user: user, echo-index: echo-index })
)

;; Get user's total echo count
(define-read-only (get-user-echo-count (user principal))
  (default-to u0 (get count (map-get? user-echo-counters { user: user })))
)

;; Get current message counter
(define-read-only (get-message-counter)
  (var-get message-counter)
)

;; Get platform fee
(define-read-only (get-platform-fee)
  (var-get platform-fee)
)

;; Private Functions

;; Update user message count
(define-private (update-user-message-count (user principal))
  (let
    (
      (current-profile (get-user-profile user))
      (new-message-count (+ (get message-count current-profile) u1))
    )
    (map-set user-profiles
      { user: user }
      (merge current-profile { message-count: new-message-count })
    )
  )
)

;; Update user echo count
(define-private (update-user-echo-count (user principal))
  (let
    (
      (current-profile (get-user-profile user))
      (new-echo-count (+ (get echo-count current-profile) u1))
    )
    (map-set user-profiles
      { user: user }
      (merge current-profile { echo-count: new-echo-count })
    )
  )
)

;; Update author reputation when their message gets echoed
(define-private (update-author-reputation (author principal))
  (let
    (
      (current-profile (get-user-profile author))
      (new-reputation (+ (get reputation current-profile) u1))
    )
    (map-set user-profiles
      { user: author }
      (merge current-profile { reputation: new-reputation })
    )
  )
)

;; Update user's total tips received
(define-private (update-user-tips-received (user principal) (amount uint))
  (let
    (
      (current-profile (get-user-profile user))
      (new-total (+ (get total-tips-received current-profile) amount))
    )
    (map-set user-profiles
      { user: user }
      (merge current-profile { total-tips-received: new-total })
    )
  )
)

;; Admin Functions

;; Update platform fee (only contract owner)
(define-public (set-platform-fee (new-fee uint))
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
    (asserts! (<= new-fee u50000) ERR-INVALID-MESSAGE) ;; Max 5% fee
    (var-set platform-fee new-fee)
    (ok true)
  )
)