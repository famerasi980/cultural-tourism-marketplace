;; Cultural Tourism Marketplace Smart Contract
;; A blockchain platform connecting travelers with verified local guides through tokenized tourism packages

;; Constants
(define-constant contract-owner tx-sender)
(define-constant platform-fee-percentage u5)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-unauthorized (err u102))
(define-constant err-already-exists (err u103))
(define-constant err-invalid-amount (err u104))
(define-constant err-invalid-status (err u105))
(define-constant err-package-inactive (err u106))
(define-constant err-insufficient-capacity (err u107))
(define-constant err-invalid-rating (err u108))
(define-constant err-already-rated (err u109))
(define-constant err-payment-failed (err u110))
(define-constant err-invalid-params (err u111))

;; Data Variables
(define-data-var next-package-id uint u1)
(define-data-var next-booking-id uint u1)
(define-data-var platform-balance uint u0)
(define-data-var total-guides uint u0)
(define-data-var total-bookings uint u0)
(define-data-var total-revenue uint u0)

;; Data Maps

;; Guide registry
(define-map guides
  principal
  {
    verified: bool,
    total-bookings: uint,
    total-earnings: uint,
    rating-sum: uint,
    rating-count: uint,
    active: bool,
    joined-at: uint
  }
)

;; Tourism packages
(define-map packages
  uint
  {
    guide: principal,
    name: (string-ascii 100),
    description: (string-ascii 500),
    price: uint,
    duration-hours: uint,
    max-capacity: uint,
    current-bookings: uint,
    active: bool,
    created-at: uint
  }
)

;; Bookings
(define-map bookings
  uint
  {
    package-id: uint,
    guide: principal,
    traveler: principal,
    amount: uint,
    status: (string-ascii 20),
    created-at: uint,
    completed-at: (optional uint),
    rated: bool
  }
)

;; Guide package index
(define-map guide-package-ids
  { guide: principal, index: uint }
  uint
)

(define-map guide-package-count
  principal
  uint
)

;; Traveler booking index
(define-map traveler-booking-ids
  { traveler: principal, index: uint }
  uint
)

(define-map traveler-booking-count
  principal
  uint
)

;; Ratings
(define-map booking-ratings
  uint
  {
    rating: uint,
    review: (string-ascii 500),
    timestamp: uint
  }
)

;; Private Functions

(define-private (calculate-platform-fee (amount uint))
  (/ (* amount platform-fee-percentage) u100)
)

(define-private (calculate-guide-payout (amount uint))
  (- amount (calculate-platform-fee amount))
)

(define-private (get-average-rating (rating-sum uint) (rating-count uint))
  (if (> rating-count u0)
    (/ rating-sum rating-count)
    u0
  )
)

;; Public Functions

;; Guide Registration
(define-public (register-guide)
  (let
    (
      (caller tx-sender)
    )
    (asserts! (is-none (map-get? guides caller)) err-already-exists)
    (map-set guides caller {
      verified: false,
      total-bookings: u0,
      total-earnings: u0,
      rating-sum: u0,
      rating-count: u0,
      active: true,
      joined-at: stacks-block-height
    })
    (var-set total-guides (+ (var-get total-guides) u1))
    (ok true)
  )
)

;; Verify guide (owner only)
(define-public (verify-guide (guide principal))
  (let
    (
      (guide-data (unwrap! (map-get? guides guide) err-not-found))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (map-set guides guide (merge guide-data { verified: true }))
    (ok true)
  )
)

;; Create tourism package
(define-public (create-package 
  (name (string-ascii 100))
  (description (string-ascii 500))
  (price uint)
  (duration-hours uint)
  (max-capacity uint)
)
  (let
    (
      (caller tx-sender)
      (package-id (var-get next-package-id))
      (guide-data (unwrap! (map-get? guides caller) err-unauthorized))
      (package-count (default-to u0 (map-get? guide-package-count caller)))
    )
    (asserts! (> price u0) err-invalid-amount)
    (asserts! (> duration-hours u0) err-invalid-params)
    (asserts! (> max-capacity u0) err-invalid-params)
    (asserts! (get verified guide-data) err-unauthorized)
    
    (map-set packages package-id {
      guide: caller,
      name: name,
      description: description,
      price: price,
      duration-hours: duration-hours,
      max-capacity: max-capacity,
      current-bookings: u0,
      active: true,
      created-at: stacks-block-height
    })
    
    (map-set guide-package-ids { guide: caller, index: package-count } package-id)
    (map-set guide-package-count caller (+ package-count u1))
    (var-set next-package-id (+ package-id u1))
    (ok package-id)
  )
)

;; Update package
(define-public (update-package
  (package-id uint)
  (name (string-ascii 100))
  (description (string-ascii 500))
  (price uint)
  (duration-hours uint)
  (max-capacity uint)
)
  (let
    (
      (caller tx-sender)
      (package-data (unwrap! (map-get? packages package-id) err-not-found))
    )
    (asserts! (is-eq caller (get guide package-data)) err-unauthorized)
    (asserts! (> price u0) err-invalid-amount)
    (asserts! (>= max-capacity (get current-bookings package-data)) err-invalid-params)
    
    (map-set packages package-id (merge package-data {
      name: name,
      description: description,
      price: price,
      duration-hours: duration-hours,
      max-capacity: max-capacity
    }))
    (ok true)
  )
)

;; Toggle package status
(define-public (toggle-package-status (package-id uint))
  (let
    (
      (caller tx-sender)
      (package-data (unwrap! (map-get? packages package-id) err-not-found))
    )
    (asserts! (is-eq caller (get guide package-data)) err-unauthorized)
    (map-set packages package-id (merge package-data {
      active: (not (get active package-data))
    }))
    (ok true)
  )
)

;; Book package
(define-public (book-package (package-id uint))
  (let
    (
      (caller tx-sender)
      (booking-id (var-get next-booking-id))
      (package-data (unwrap! (map-get? packages package-id) err-not-found))
      (guide (get guide package-data))
      (price (get price package-data))
      (platform-fee (calculate-platform-fee price))
      (guide-amount (calculate-guide-payout price))
      (traveler-count (default-to u0 (map-get? traveler-booking-count caller)))
      (guide-data (unwrap! (map-get? guides guide) err-not-found))
    )
    (asserts! (get active package-data) err-package-inactive)
    (asserts! (< (get current-bookings package-data) (get max-capacity package-data)) err-insufficient-capacity)
    (asserts! (not (is-eq caller guide)) err-unauthorized)
    
    (try! (stx-transfer? price caller (as-contract tx-sender)))
    
    (map-set bookings booking-id {
      package-id: package-id,
      guide: guide,
      traveler: caller,
      amount: price,
      status: "confirmed",
      created-at: stacks-block-height,
      completed-at: none,
      rated: false
    })
    
    (map-set packages package-id (merge package-data {
      current-bookings: (+ (get current-bookings package-data) u1)
    }))
    
    (map-set traveler-booking-ids { traveler: caller, index: traveler-count } booking-id)
    (map-set traveler-booking-count caller (+ traveler-count u1))
    
    (var-set next-booking-id (+ booking-id u1))
    (var-set total-bookings (+ (var-get total-bookings) u1))
    (var-set total-revenue (+ (var-get total-revenue) price))
    (var-set platform-balance (+ (var-get platform-balance) platform-fee))
    
    (ok booking-id)
  )
)

;; Complete booking
(define-public (complete-booking (booking-id uint))
  (let
    (
      (caller tx-sender)
      (booking-data (unwrap! (map-get? bookings booking-id) err-not-found))
      (guide (get guide booking-data))
      (guide-data (unwrap! (map-get? guides guide) err-not-found))
      (amount (get amount booking-data))
      (guide-payout (calculate-guide-payout amount))
    )
    (asserts! (is-eq caller guide) err-unauthorized)
    (asserts! (is-eq (get status booking-data) "confirmed") err-invalid-status)
    
    (try! (as-contract (stx-transfer? guide-payout tx-sender guide)))
    
    (map-set bookings booking-id (merge booking-data {
      status: "completed",
      completed-at: (some stacks-block-height)
    }))
    
    (map-set guides guide (merge guide-data {
      total-bookings: (+ (get total-bookings guide-data) u1),
      total-earnings: (+ (get total-earnings guide-data) guide-payout)
    }))
    
    (ok true)
  )
)

;; Cancel booking
(define-public (cancel-booking (booking-id uint))
  (let
    (
      (caller tx-sender)
      (booking-data (unwrap! (map-get? bookings booking-id) err-not-found))
      (traveler (get traveler booking-data))
      (package-id (get package-id booking-data))
      (package-data (unwrap! (map-get? packages package-id) err-not-found))
      (refund-amount (get amount booking-data))
    )
    (asserts! (is-eq caller traveler) err-unauthorized)
    (asserts! (is-eq (get status booking-data) "confirmed") err-invalid-status)
    
    (try! (as-contract (stx-transfer? refund-amount tx-sender traveler)))
    
    (map-set bookings booking-id (merge booking-data {
      status: "cancelled"
    }))
    
    (map-set packages package-id (merge package-data {
      current-bookings: (- (get current-bookings package-data) u1)
    }))
    
    (ok true)
  )
)

;; Submit rating
(define-public (submit-rating 
  (booking-id uint)
  (rating uint)
  (review (string-ascii 500))
)
  (let
    (
      (caller tx-sender)
      (booking-data (unwrap! (map-get? bookings booking-id) err-not-found))
      (guide (get guide booking-data))
      (guide-data (unwrap! (map-get? guides guide) err-not-found))
    )
    (asserts! (is-eq caller (get traveler booking-data)) err-unauthorized)
    (asserts! (is-eq (get status booking-data) "completed") err-invalid-status)
    (asserts! (not (get rated booking-data)) err-already-rated)
    (asserts! (and (>= rating u1) (<= rating u5)) err-invalid-rating)
    
    (map-set booking-ratings booking-id {
      rating: rating,
      review: review,
      timestamp: stacks-block-height
    })
    
    (map-set bookings booking-id (merge booking-data {
      rated: true
    }))
    
    (map-set guides guide (merge guide-data {
      rating-sum: (+ (get rating-sum guide-data) rating),
      rating-count: (+ (get rating-count guide-data) u1)
    }))
    
    (ok true)
  )
)

;; Withdraw platform fees (owner only)
(define-public (withdraw-platform-fees (amount uint))
  (let
    (
      (balance (var-get platform-balance))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (<= amount balance) err-invalid-amount)
    
    (try! (as-contract (stx-transfer? amount tx-sender contract-owner)))
    (var-set platform-balance (- balance amount))
    (ok true)
  )
)

;; Read-only Functions

;; Get guide info
(define-read-only (get-guide (guide principal))
  (map-get? guides guide)
)

;; Get guide average rating
(define-read-only (get-guide-rating (guide principal))
  (match (map-get? guides guide)
    guide-data (ok (get-average-rating (get rating-sum guide-data) (get rating-count guide-data)))
    err-not-found
  )
)

;; Get package details
(define-read-only (get-package (package-id uint))
  (map-get? packages package-id)
)

;; Get booking details
(define-read-only (get-booking (booking-id uint))
  (map-get? bookings booking-id)
)

;; Get booking rating
(define-read-only (get-booking-rating (booking-id uint))
  (map-get? booking-ratings booking-id)
)

;; Get guide package by index
(define-read-only (get-guide-package-at-index (guide principal) (index uint))
  (match (map-get? guide-package-ids { guide: guide, index: index })
    package-id (map-get? packages package-id)
    none
  )
)

;; Get guide package count
(define-read-only (get-guide-package-count (guide principal))
  (ok (default-to u0 (map-get? guide-package-count guide)))
)

;; Get traveler booking by index
(define-read-only (get-traveler-booking-at-index (traveler principal) (index uint))
  (match (map-get? traveler-booking-ids { traveler: traveler, index: index })
    booking-id (map-get? bookings booking-id)
    none
  )
)

;; Get traveler booking count
(define-read-only (get-traveler-booking-count (traveler principal))
  (ok (default-to u0 (map-get? traveler-booking-count traveler)))
)

;; Platform statistics
(define-read-only (get-platform-stats)
  (ok {
    total-guides: (var-get total-guides),
    total-bookings: (var-get total-bookings),
    total-revenue: (var-get total-revenue),
    platform-balance: (var-get platform-balance),
    next-package-id: (var-get next-package-id),
    next-booking-id: (var-get next-booking-id)
  })
)

;; Get platform balance
(define-read-only (get-platform-balance)
  (ok (var-get platform-balance))
)

;; Check if guide is verified
(define-read-only (is-guide-verified (guide principal))
  (match (map-get? guides guide)
    guide-data (ok (get verified guide-data))
    err-not-found
  )
)

;; Check package availability
(define-read-only (is-package-available (package-id uint))
  (match (map-get? packages package-id)
    package-data (ok (and 
      (get active package-data)
      (< (get current-bookings package-data) (get max-capacity package-data))
    ))
    err-not-found
  )
)

;; title: tourism-marketplace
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

