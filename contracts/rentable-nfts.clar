(define-non-fungible-token rentable-nft uint)

(define-data-var next-token-id uint u1)

(define-map token-owners uint principal)
(define-map token-renters uint principal)
(define-map rental-expiry uint uint)
(define-map rental-prices uint uint)
(define-map token-metadata uint {name: (string-ascii 50), description: (string-ascii 200)})
(define-map auction-info uint {
  start-block: uint,
  end-block: uint,
  min-bid: uint,
  duration: uint,
  active: bool
})
(define-map auction-bids uint {bidder: principal, amount: uint})
(define-map auction-bid-history uint (list 20 {bidder: principal, amount: uint, block: uint}))
(define-map token-creators uint principal)
(define-map creator-royalty-rates uint uint)
(define-map creator-earnings uint uint)

(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-token-owner (err u101))
(define-constant err-token-not-found (err u102))
(define-constant err-already-rented (err u103))
(define-constant err-not-available-for-rent (err u104))
(define-constant err-insufficient-payment (err u105))
(define-constant err-rental-expired (err u106))
(define-constant err-not-renter (err u107))
(define-constant err-transfer-failed (err u108))
(define-constant err-auction-not-found (err u109))
(define-constant err-auction-ended (err u110))
(define-constant err-auction-not-ended (err u111))
(define-constant err-bid-too-low (err u112))
(define-constant err-auction-active (err u113))
(define-constant err-invalid-royalty-rate (err u114))
(define-constant err-creator-not-found (err u115))
(define-constant err-batch-limit-exceeded (err u116))
(define-constant err-batch-operation-failed (err u117))

(define-read-only (get-last-token-id)
  (- (var-get next-token-id) u1)
)

(define-read-only (get-token-uri (token-id uint))
  (ok none)
)

(define-read-only (get-owner (token-id uint))
  (ok (nft-get-owner? rentable-nft token-id))
)

(define-read-only (get-token-owner (token-id uint))
  (map-get? token-owners token-id)
)

(define-read-only (get-token-renter (token-id uint))
  (map-get? token-renters token-id)
)

(define-read-only (get-rental-expiry (token-id uint))
  (map-get? rental-expiry token-id)
)

(define-read-only (get-rental-price (token-id uint))
  (map-get? rental-prices token-id)
)

(define-read-only (get-token-metadata (token-id uint))
  (map-get? token-metadata token-id)
)

(define-read-only (get-auction-info (token-id uint))
  (map-get? auction-info token-id)
)

(define-read-only (get-current-bid (token-id uint))
  (map-get? auction-bids token-id)
)

(define-read-only (get-bid-history (token-id uint))
  (map-get? auction-bid-history token-id)
)

(define-read-only (is-auction-active (token-id uint))
  (match (map-get? auction-info token-id)
    info (and (get active info) (>= stacks-block-height (get start-block info)) (<= stacks-block-height (get end-block info)))
    false
  )
)

(define-read-only (get-token-creator (token-id uint))
  (map-get? token-creators token-id)
)

(define-read-only (get-creator-royalty-rate (token-id uint))
  (map-get? creator-royalty-rates token-id)
)

(define-read-only (get-creator-earnings (token-id uint))
  (default-to u0 (map-get? creator-earnings token-id))
)

(define-read-only (is-rental-active (token-id uint))
  (match (map-get? rental-expiry token-id)
    expiry (> expiry stacks-block-height)
    false
  )
)

(define-read-only (can-use-token (token-id uint) (user principal))
  (let ((owner (map-get? token-owners token-id))
        (renter (map-get? token-renters token-id))
        (expiry (map-get? rental-expiry token-id)))
    (if (is-some owner)
      (if (is-eq (some user) owner)
        true
        (if (and (is-some renter) (is-some expiry))
          (and (is-eq (some user) renter) (> (unwrap-panic expiry) stacks-block-height))
          false))
      false))
)

(define-public (mint-nft (recipient principal) (name (string-ascii 50)) (description (string-ascii 200)))
  (let ((token-id (var-get next-token-id)))
    (try! (nft-mint? rentable-nft token-id recipient))
    (map-set token-owners token-id recipient)
    (map-set token-metadata token-id {name: name, description: description})
    (map-set token-creators token-id tx-sender)
    (map-set creator-earnings token-id u0)
    (var-set next-token-id (+ token-id u1))
    (ok token-id))
)

(define-public (transfer (token-id uint) (sender principal) (recipient principal))
  (begin
    (asserts! (is-eq tx-sender sender) err-not-token-owner)
    (asserts! (is-eq (some sender) (map-get? token-owners token-id)) err-not-token-owner)
    (asserts! (not (is-rental-active token-id)) err-already-rented)
    (try! (nft-transfer? rentable-nft token-id sender recipient))
    (map-set token-owners token-id recipient)
    (ok true))
)

(define-public (set-rental-price (token-id uint) (price uint))
  (let ((owner (map-get? token-owners token-id)))
    (asserts! (is-some owner) err-token-not-found)
    (asserts! (is-eq tx-sender (unwrap-panic owner)) err-not-token-owner)
    (asserts! (not (is-rental-active token-id)) err-already-rented)
    (map-set rental-prices token-id price)
    (ok true))
)

(define-public (rent-token (token-id uint) (duration uint))
  (let ((owner (map-get? token-owners token-id))
        (price (map-get? rental-prices token-id))
        (creator (map-get? token-creators token-id))
        (royalty-rate (map-get? creator-royalty-rates token-id)))
    (asserts! (is-some owner) err-token-not-found)
    (asserts! (is-some price) err-not-available-for-rent)
    (asserts! (not (is-rental-active token-id)) err-already-rented)
    (asserts! (not (is-eq tx-sender (unwrap-panic owner))) err-not-token-owner)
    (let ((total-cost (* (unwrap-panic price) duration)))
      (match royalty-rate
        rate (if (and (is-some creator) (> rate u0))
          (let ((royalty-amount (/ (* total-cost rate) u10000))
                (owner-amount (- total-cost royalty-amount)))
            (try! (stx-transfer? royalty-amount tx-sender (unwrap-panic creator)))
            (try! (stx-transfer? owner-amount tx-sender (unwrap-panic owner)))
            (map-set creator-earnings token-id 
              (+ (get-creator-earnings token-id) royalty-amount)))
          (try! (stx-transfer? total-cost tx-sender (unwrap-panic owner))))
        (try! (stx-transfer? total-cost tx-sender (unwrap-panic owner))))
      (map-set token-renters token-id tx-sender)
      (map-set rental-expiry token-id (+ stacks-block-height duration))
      (ok true)))
)

(define-public (end-rental (token-id uint))
  (let ((owner (map-get? token-owners token-id))
        (renter (map-get? token-renters token-id)))
    (asserts! (is-some owner) err-token-not-found)
    (asserts! (or (is-eq tx-sender (unwrap-panic owner)) 
                  (and (is-some renter) (is-eq tx-sender (unwrap-panic renter))))
              err-not-token-owner)
    (map-delete token-renters token-id)
    (map-delete rental-expiry token-id)
    (ok true))
)

(define-public (use-token (token-id uint))
  (begin
    (asserts! (can-use-token token-id tx-sender) err-not-renter)
    (ok true))
)

(define-public (extend-rental (token-id uint) (additional-duration uint))
  (let ((owner (map-get? token-owners token-id))
        (renter (map-get? token-renters token-id))
        (price (map-get? rental-prices token-id))
        (current-expiry (map-get? rental-expiry token-id)))
    (asserts! (is-some owner) err-token-not-found)
    (asserts! (is-some renter) err-rental-expired)
    (asserts! (is-some price) err-not-available-for-rent)
    (asserts! (is-some current-expiry) err-rental-expired)
    (asserts! (is-eq tx-sender (unwrap-panic renter)) err-not-renter)
    (asserts! (> (unwrap-panic current-expiry) stacks-block-height) err-rental-expired)
    (let ((extension-cost (* (unwrap-panic price) additional-duration)))
      (try! (stx-transfer? extension-cost tx-sender (unwrap-panic owner)))
      (map-set rental-expiry token-id (+ (unwrap-panic current-expiry) additional-duration))
      (ok true)))
)

(define-public (remove-from-rental (token-id uint))
  (let ((owner (map-get? token-owners token-id)))
    (asserts! (is-some owner) err-token-not-found)
    (asserts! (is-eq tx-sender (unwrap-panic owner)) err-not-token-owner)
    (asserts! (not (is-rental-active token-id)) err-already-rented)
    (map-delete rental-prices token-id)
    (ok true))
)

(define-public (start-rental-auction (token-id uint) (min-bid uint) (duration-blocks uint) (rental-duration uint))
  (let ((owner (map-get? token-owners token-id)))
    (asserts! (is-some owner) err-token-not-found)
    (asserts! (is-eq tx-sender (unwrap-panic owner)) err-not-token-owner)
    (asserts! (not (is-rental-active token-id)) err-already-rented)
    (asserts! (not (is-auction-active token-id)) err-auction-active)
    (map-set auction-info token-id {
      start-block: stacks-block-height,
      end-block: (+ stacks-block-height duration-blocks),
      min-bid: min-bid,
      duration: rental-duration,
      active: true
    })
    (map-set auction-bid-history token-id (list))
    (ok true))
)

(define-public (place-bid (token-id uint) (bid-amount uint))
  (let ((auction (map-get? auction-info token-id))
        (current-bid (map-get? auction-bids token-id))
        (owner (map-get? token-owners token-id)))
    (asserts! (is-some auction) err-auction-not-found)
    (asserts! (is-some owner) err-token-not-found)
    (asserts! (not (is-eq tx-sender (unwrap-panic owner))) err-not-token-owner)
    (asserts! (is-auction-active token-id) err-auction-ended)
    (let ((auction-data (unwrap-panic auction)))
      (asserts! (>= bid-amount (get min-bid auction-data)) err-bid-too-low)
      (match current-bid
        existing-bid 
          (begin
            (asserts! (> bid-amount (get amount existing-bid)) err-bid-too-low)
            (try! (stx-transfer? (get amount existing-bid) (as-contract tx-sender) (get bidder existing-bid))))
        true)
      (try! (stx-transfer? bid-amount tx-sender (as-contract tx-sender)))
      (map-set auction-bids token-id {bidder: tx-sender, amount: bid-amount})
      (let ((current-history (default-to (list) (map-get? auction-bid-history token-id))))
        (map-set auction-bid-history token-id 
          (unwrap-panic (as-max-len? 
            (append current-history {bidder: tx-sender, amount: bid-amount, block: stacks-block-height}) 
            u20))))
      (ok true)))
)

(define-public (finalize-auction (token-id uint))
  (let ((auction (map-get? auction-info token-id))
        (winning-bid (map-get? auction-bids token-id))
        (owner (map-get? token-owners token-id)))
    (asserts! (is-some auction) err-auction-not-found)
    (asserts! (is-some owner) err-token-not-found)
    (let ((auction-data (unwrap-panic auction)))
      (asserts! (> stacks-block-height (get end-block auction-data)) err-auction-not-ended)
      (asserts! (get active auction-data) err-auction-ended)
      (match winning-bid
        bid 
          (begin
            (try! (stx-transfer? (get amount bid) (as-contract tx-sender) (unwrap-panic owner)))
            (map-set token-renters token-id (get bidder bid))
            (map-set rental-expiry token-id (+ stacks-block-height (get duration auction-data))))
        true)
      (map-set auction-info token-id (merge auction-data {active: false}))
      (map-delete auction-bids token-id)
      (ok true)))
)

(define-public (cancel-auction (token-id uint))
  (let ((auction (map-get? auction-info token-id))
        (current-bid (map-get? auction-bids token-id))
        (owner (map-get? token-owners token-id)))
    (asserts! (is-some auction) err-auction-not-found)
    (asserts! (is-some owner) err-token-not-found)
    (asserts! (is-eq tx-sender (unwrap-panic owner)) err-not-token-owner)
    (let ((auction-data (unwrap-panic auction)))
      (asserts! (get active auction-data) err-auction-ended)
      (match current-bid
        bid (try! (stx-transfer? (get amount bid) (as-contract tx-sender) (get bidder bid)))
        true)
      (map-set auction-info token-id (merge auction-data {active: false}))
      (map-delete auction-bids token-id)
      (ok true)))
)

(define-public (set-creator-royalty-rate (token-id uint) (rate uint))
  (let ((creator (map-get? token-creators token-id)))
    (asserts! (is-some creator) err-creator-not-found)
    (asserts! (is-eq tx-sender (unwrap-panic creator)) err-not-token-owner)
    (asserts! (<= rate u10000) err-invalid-royalty-rate)
    (map-set creator-royalty-rates token-id rate)
    (ok true))
)

(define-public (withdraw-creator-earnings (token-id uint))
  (let ((creator (map-get? token-creators token-id))
        (earnings (get-creator-earnings token-id)))
    (asserts! (is-some creator) err-creator-not-found)
    (asserts! (is-eq tx-sender (unwrap-panic creator)) err-not-token-owner)
    (asserts! (> earnings u0) err-insufficient-payment)
    (try! (stx-transfer? earnings (as-contract tx-sender) tx-sender))
    (map-set creator-earnings token-id u0)
    (ok earnings))
)

(define-private (batch-mint-helper (recipient-name-desc {recipient: principal, name: (string-ascii 50), description: (string-ascii 200)}) (acc {success: bool, tokens: (list 50 uint)}))
  (if (get success acc)
    (match (mint-nft (get recipient recipient-name-desc) (get name recipient-name-desc) (get description recipient-name-desc))
      token-id (let ((current-tokens (get tokens acc)))
                 {success: true, 
                  tokens: (unwrap-panic (as-max-len? (append current-tokens token-id) u50))})
      error {success: false, tokens: (get tokens acc)})
    acc)
)

(define-private (batch-transfer-helper (transfer-data {token-id: uint, sender: principal, recipient: principal}) (acc {success: bool, count: uint}))
  (if (get success acc)
    (match (transfer (get token-id transfer-data) (get sender transfer-data) (get recipient transfer-data))
      result {success: true, count: (+ (get count acc) u1)}
      error {success: false, count: (get count acc)})
    acc)
)

(define-private (batch-price-helper (price-data {token-id: uint, price: uint}) (acc {success: bool, count: uint}))
  (if (get success acc)
    (match (set-rental-price (get token-id price-data) (get price price-data))
      result {success: true, count: (+ (get count acc) u1)}
      error {success: false, count: (get count acc)})
    acc)
)

(define-public (batch-mint (recipients-data (list 50 {recipient: principal, name: (string-ascii 50), description: (string-ascii 200)})))
  (let ((batch-size (len recipients-data)))
    (asserts! (<= batch-size u50) err-batch-limit-exceeded)
    (let ((result (fold batch-mint-helper recipients-data {success: true, tokens: (list)})))
      (if (get success result)
        (ok (get tokens result))
        err-batch-operation-failed)))
)

(define-public (batch-transfer (transfers-data (list 20 {token-id: uint, sender: principal, recipient: principal})))
  (let ((batch-size (len transfers-data)))
    (asserts! (<= batch-size u20) err-batch-limit-exceeded)
    (let ((result (fold batch-transfer-helper transfers-data {success: true, count: u0})))
      (if (get success result)
        (ok (get count result))
        err-batch-operation-failed)))
)

(define-public (batch-set-rental-prices (price-data (list 30 {token-id: uint, price: uint})))
  (let ((batch-size (len price-data)))
    (asserts! (<= batch-size u30) err-batch-limit-exceeded)
    (let ((result (fold batch-price-helper price-data {success: true, count: u0})))
      (if (get success result)
        (ok (get count result))
        err-batch-operation-failed)))
)

(define-public (get-rental-info (token-id uint))
  (ok {
    owner: (map-get? token-owners token-id),
    renter: (map-get? token-renters token-id),
    expiry: (map-get? rental-expiry token-id),
    price: (map-get? rental-prices token-id),
    active: (is-rental-active token-id)
  })
)