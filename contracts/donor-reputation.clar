;; Blood Bank Donor Reputation Tokens
;; A gamified system rewarding recurring blood donors with reputation points and badges

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-authorized (err u101))
(define-constant err-donor-not-found (err u102))
(define-constant err-donor-exists (err u103))
(define-constant err-invalid-blood-type (err u104))
(define-constant err-invalid-donation-type (err u105))
(define-constant err-invalid-volume (err u106))
(define-constant err-blood-bank-not-authorized (err u107))
(define-constant err-blood-bank-exists (err u108))
(define-constant err-donation-not-found (err u109))
(define-constant err-invalid-donor (err u110))

;; Points for different donation types
(define-constant points-whole-blood u100)
(define-constant points-plasma u75)
(define-constant points-platelets u125)

;; Badge tier thresholds (by donation count)
(define-constant bronze-threshold u1)
(define-constant silver-threshold u6)
(define-constant gold-threshold u16)
(define-constant platinum-threshold u31)
(define-constant diamond-threshold u51)
(define-constant elite-threshold u100)

;; Streak bonus multipliers (in basis points, 10000 = 1x)
(define-constant streak-3-multiplier u11000) ;; 1.1x
(define-constant streak-5-multiplier u12500) ;; 1.25x
(define-constant streak-10-multiplier u15000) ;; 1.5x

;; Data Variables
(define-data-var total-donors uint u0)
(define-data-var total-donations uint u0)
(define-data-var total-points-distributed uint u0)

;; Data Maps
;; Authorized blood banks
(define-map authorized-blood-banks principal bool)

;; Donor profiles
(define-map donors
  principal
  {
    blood-type: (string-ascii 3),
    total-points: uint,
    total-donations: uint,
    registration-block: uint,
    last-donation-block: uint,
    current-streak: uint,
    longest-streak: uint,
    badge-tier: uint,
    is-active: bool
  }
)

;; Individual donation records
(define-map donations
  uint
  {
    donor: principal,
    blood-bank: principal,
    donation-type: (string-ascii 10),
    volume-ml: uint,
    points-earned: uint,
    donation-block: uint,
    is-emergency: bool
  }
)

;; Donor donation history (mapping donation IDs to donors)
(define-map donor-donation-list
  { donor: principal, donation-index: uint }
  uint
)

;; Blood type statistics
(define-map blood-type-stats
  (string-ascii 3)
  {
    donor-count: uint,
    total-donations: uint,
    total-volume: uint
  }
)

;; Badge achievements
(define-map donor-badges
  { donor: principal, badge-tier: uint }
  {
    achieved-at-block: uint,
    donation-count-at-achievement: uint
  }
)

;; Emergency donation bonus tracking
(define-map emergency-donation-bonuses
  principal
  uint
)

;; Private Functions

;; Validate blood type
(define-private (is-valid-blood-type (blood-type (string-ascii 3)))
  (or
    (is-eq blood-type "A+")
    (is-eq blood-type "A-")
    (is-eq blood-type "B+")
    (is-eq blood-type "B-")
    (is-eq blood-type "AB+")
    (is-eq blood-type "AB-")
    (is-eq blood-type "O+")
    (is-eq blood-type "O-")
  )
)

;; Validate donation type
(define-private (is-valid-donation-type (donation-type (string-ascii 10)))
  (or
    (is-eq donation-type "whole")
    (is-eq donation-type "plasma")
    (is-eq donation-type "platelets")
  )
)

;; Calculate base points for donation type
(define-private (calculate-base-points (donation-type (string-ascii 10)))
  (if (is-eq donation-type "whole")
    points-whole-blood
    (if (is-eq donation-type "plasma")
      points-plasma
      points-platelets
    )
  )
)

;; Calculate streak multiplier
(define-private (get-streak-multiplier (streak uint))
  (if (>= streak u10)
    streak-10-multiplier
    (if (>= streak u5)
      streak-5-multiplier
      (if (>= streak u3)
        streak-3-multiplier
        u10000
      )
    )
  )
)

;; Apply streak bonus to points
(define-private (apply-streak-bonus (base-points uint) (streak uint))
  (let
    (
      (multiplier (get-streak-multiplier streak))
    )
    (/ (* base-points multiplier) u10000)
  )
)

;; Determine badge tier based on donation count
(define-private (determine-badge-tier (donation-count uint))
  (if (>= donation-count elite-threshold)
    u6
    (if (>= donation-count diamond-threshold)
      u5
      (if (>= donation-count platinum-threshold)
        u4
        (if (>= donation-count gold-threshold)
          u3
          (if (>= donation-count silver-threshold)
            u2
            (if (>= donation-count bronze-threshold)
              u1
              u0
            )
          )
        )
      )
    )
  )
)

;; Update donor statistics
(define-private (update-blood-type-stats (blood-type (string-ascii 3)) (volume uint))
  (let
    (
      (current-stats (default-to
        { donor-count: u0, total-donations: u0, total-volume: u0 }
        (map-get? blood-type-stats blood-type)
      ))
    )
    (map-set blood-type-stats blood-type
      {
        donor-count: (get donor-count current-stats),
        total-donations: (+ (get total-donations current-stats) u1),
        total-volume: (+ (get total-volume current-stats) volume)
      }
    )
  )
)

;; Check and award new badges
(define-private (check-and-award-badge (donor principal) (new-donation-count uint) (old-tier uint))
  (let
    (
      (new-tier (determine-badge-tier new-donation-count))
    )
    (if (> new-tier old-tier)
      (begin
        (map-set donor-badges
          { donor: donor, badge-tier: new-tier }
          {
            achieved-at-block: stacks-block-height,
            donation-count-at-achievement: new-donation-count
          }
        )
        new-tier
      )
      old-tier
    )
  )
)

;; Public Functions

;; Register as a blood donor
(define-public (register-donor (blood-type (string-ascii 3)))
  (let
    (
      (donor tx-sender)
    )
    (asserts! (is-valid-blood-type blood-type) err-invalid-blood-type)
    (asserts! (is-none (map-get? donors donor)) err-donor-exists)
    
    (map-set donors donor
      {
        blood-type: blood-type,
        total-points: u0,
        total-donations: u0,
        registration-block: stacks-block-height,
        last-donation-block: u0,
        current-streak: u0,
        longest-streak: u0,
        badge-tier: u0,
        is-active: true
      }
    )
    
    ;; Update blood type statistics
    (let
      (
        (current-stats (default-to
          { donor-count: u0, total-donations: u0, total-volume: u0 }
          (map-get? blood-type-stats blood-type)
        ))
      )
      (map-set blood-type-stats blood-type
        {
          donor-count: (+ (get donor-count current-stats) u1),
          total-donations: (get total-donations current-stats),
          total-volume: (get total-volume current-stats)
        }
      )
    )
    
    (var-set total-donors (+ (var-get total-donors) u1))
    (ok true)
  )
)

;; Authorize a blood bank (owner only)
(define-public (authorize-blood-bank (blood-bank principal))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (is-none (map-get? authorized-blood-banks blood-bank)) err-blood-bank-exists)
    (map-set authorized-blood-banks blood-bank true)
    (ok true)
  )
)

;; Revoke blood bank authorization (owner only)
(define-public (revoke-blood-bank (blood-bank principal))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (map-delete authorized-blood-banks blood-bank)
    (ok true)
  )
)

;; Record a donation (blood bank only)
(define-public (record-donation 
  (donor principal) 
  (donation-type (string-ascii 10)) 
  (volume-ml uint)
  (is-emergency bool)
)
  (let
    (
      (blood-bank tx-sender)
      (donor-data (unwrap! (map-get? donors donor) err-donor-not-found))
      (donation-id (var-get total-donations))
      (base-points (calculate-base-points donation-type))
      (current-streak (+ (get current-streak donor-data) u1))
      (points-with-streak (apply-streak-bonus base-points current-streak))
      (emergency-bonus (if is-emergency (/ points-with-streak u2) u0))
      (total-points (+ points-with-streak emergency-bonus))
      (new-donation-count (+ (get total-donations donor-data) u1))
      (old-badge-tier (get badge-tier donor-data))
      (new-badge-tier (check-and-award-badge donor new-donation-count old-badge-tier))
    )
    ;; Verify authorization
    (asserts! (default-to false (map-get? authorized-blood-banks blood-bank)) err-blood-bank-not-authorized)
    (asserts! (is-valid-donation-type donation-type) err-invalid-donation-type)
    (asserts! (> volume-ml u0) err-invalid-volume)
    
    ;; Record the donation
    (map-set donations donation-id
      {
        donor: donor,
        blood-bank: blood-bank,
        donation-type: donation-type,
        volume-ml: volume-ml,
        points-earned: total-points,
        donation-block: stacks-block-height,
        is-emergency: is-emergency
      }
    )
    
    ;; Update donor donation list
    (map-set donor-donation-list
      { donor: donor, donation-index: new-donation-count }
      donation-id
    )
    
    ;; Update donor profile
    (map-set donors donor
      (merge donor-data
        {
          total-points: (+ (get total-points donor-data) total-points),
          total-donations: new-donation-count,
          last-donation-block: stacks-block-height,
          current-streak: current-streak,
          longest-streak: (if (> current-streak (get longest-streak donor-data))
            current-streak
            (get longest-streak donor-data)
          ),
          badge-tier: new-badge-tier
        }
      )
    )
    
    ;; Update blood type statistics
    (update-blood-type-stats (get blood-type donor-data) volume-ml)
    
    ;; Track emergency bonuses
    (if is-emergency
      (map-set emergency-donation-bonuses donor
        (+ (default-to u0 (map-get? emergency-donation-bonuses donor)) emergency-bonus)
      )
      true
    )
    
    ;; Update global statistics
    (var-set total-donations (+ donation-id u1))
    (var-set total-points-distributed (+ (var-get total-points-distributed) total-points))
    
    (ok donation-id)
  )
)

;; Update donor active status
(define-public (update-donor-status (is-active bool))
  (let
    (
      (donor tx-sender)
      (donor-data (unwrap! (map-get? donors donor) err-donor-not-found))
    )
    (map-set donors donor (merge donor-data { is-active: is-active }))
    (ok true)
  )
)

;; Reset donor streak (for donors who miss donation windows)
(define-public (reset-streak (donor principal))
  (let
    (
      (blood-bank tx-sender)
      (donor-data (unwrap! (map-get? donors donor) err-donor-not-found))
    )
    (asserts! (default-to false (map-get? authorized-blood-banks blood-bank)) err-blood-bank-not-authorized)
    (map-set donors donor (merge donor-data { current-streak: u0 }))
    (ok true)
  )
)

;; Read-only Functions

;; Get donor profile
(define-read-only (get-donor-profile (donor principal))
  (ok (map-get? donors donor))
)

;; Get donation details
(define-read-only (get-donation-details (donation-id uint))
  (ok (map-get? donations donation-id))
)

;; Check if blood bank is authorized
(define-read-only (is-authorized-blood-bank (blood-bank principal))
  (ok (default-to false (map-get? authorized-blood-banks blood-bank)))
)

;; Get donor's specific donation by index
(define-read-only (get-donor-donation (donor principal) (donation-index uint))
  (ok (map-get? donor-donation-list { donor: donor, donation-index: donation-index }))
)

;; Get blood type statistics
(define-read-only (get-blood-type-stats (blood-type (string-ascii 3)))
  (ok (map-get? blood-type-stats blood-type))
)

;; Get badge achievement details
(define-read-only (get-badge-details (donor principal) (badge-tier uint))
  (ok (map-get? donor-badges { donor: donor, badge-tier: badge-tier }))
)

;; Get emergency donation bonus total
(define-read-only (get-emergency-bonus-total (donor principal))
  (ok (default-to u0 (map-get? emergency-donation-bonuses donor)))
)

;; Get global statistics
(define-read-only (get-global-stats)
  (ok {
    total-donors: (var-get total-donors),
    total-donations: (var-get total-donations),
    total-points-distributed: (var-get total-points-distributed)
  })
)

;; Get donor rank by points (simplified - returns donor's points)
(define-read-only (get-donor-rank-info (donor principal))
  (let
    (
      (donor-data (map-get? donors donor))
    )
    (ok (match donor-data
      profile (some (get total-points profile))
      none
    ))
  )
)

;; Get badge tier name
(define-read-only (get-badge-name (tier uint))
  (ok 
    (if (is-eq tier u6)
      "Elite Lifesaver"
      (if (is-eq tier u5)
        "Diamond Donor"
        (if (is-eq tier u4)
          "Platinum Donor"
          (if (is-eq tier u3)
            "Gold Donor"
            (if (is-eq tier u2)
              "Silver Donor"
              (if (is-eq tier u1)
                "Bronze Donor"
                "No Badge"
              )
            )
          )
        )
      )
    )
  )
)

;; Calculate potential points for next donation
(define-read-only (calculate-next-donation-points (donor principal) (donation-type (string-ascii 10)) (is-emergency bool))
  (let
    (
      (donor-data (unwrap! (map-get? donors donor) err-donor-not-found))
      (base-points (calculate-base-points donation-type))
      (next-streak (+ (get current-streak donor-data) u1))
      (points-with-streak (apply-streak-bonus base-points next-streak))
      (emergency-bonus (if is-emergency (/ points-with-streak u2) u0))
    )
    (ok (+ points-with-streak emergency-bonus))
  )
)

;; Check if donor qualifies for next badge tier
(define-read-only (donations-until-next-badge (donor principal))
  (let
    (
      (donor-data (unwrap! (map-get? donors donor) err-donor-not-found))
      (current-donations (get total-donations donor-data))
      (current-tier (get badge-tier donor-data))
    )
    (ok
      (if (is-eq current-tier u6)
        u0
        (if (is-eq current-tier u5)
          (- elite-threshold current-donations)
          (if (is-eq current-tier u4)
            (- diamond-threshold current-donations)
            (if (is-eq current-tier u3)
              (- platinum-threshold current-donations)
              (if (is-eq current-tier u2)
                (- gold-threshold current-donations)
                (if (is-eq current-tier u1)
                  (- silver-threshold current-donations)
                  (- bronze-threshold current-donations)
                )
              )
            )
          )
        )
      )
    )
  )
)

