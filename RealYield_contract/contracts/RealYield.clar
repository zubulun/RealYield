;; title: RealYield
;; version: 1.0.0
;; summary: Tokenized exposure to inflation-adjusted securities and real yield instruments
;; description: This contract manages tokenized real yield instruments with algorithmic price feeds,
;; inflation adjustments, and yield distribution mechanisms

;; traits
;;

;; token definitions
;; SIP-010 fungible token for RealYield tokens
(define-fungible-token real-yield-token)

;; constants
;;
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-authorized (err u101))
(define-constant err-insufficient-balance (err u102))
(define-constant err-invalid-amount (err u103))
(define-constant err-oracle-not-found (err u104))
(define-constant err-stale-price (err u105))
(define-constant err-invalid-price (err u106))
(define-constant err-position-not-found (err u107))
(define-constant err-withdrawal-failed (err u108))

;; Price staleness threshold (1 hour in blocks, ~10 min per block)
(define-constant price-staleness-threshold u6)

;; Minimum deposit amount (100 tokens with 6 decimals)
(define-constant min-deposit-amount u100000000)

;; data vars
;;
(define-data-var total-value-locked uint u0)
(define-data-var base-inflation-rate uint u200) ;; 2% in basis points (100 = 1%)
(define-data-var current-yield-rate uint u500) ;; 5% annual yield in basis points
(define-data-var oracle-address (optional principal) none)
(define-data-var protocol-paused bool false)
(define-data-var last-yield-distribution-block uint u0)

;; data maps
;;

;; User positions tracking
(define-map user-positions
    principal
    {
        token-balance: uint,
        entry-price: uint,
        entry-block: uint,
        accumulated-yield: uint
    }
)

;; Price feed data from oracle
(define-map price-feeds
    {asset-id: (string-ascii 32)}
    {
        price: uint,
        last-update-block: uint,
        inflation-adjusted-price: uint
    }
)

;; Authorized oracle operators
(define-map authorized-oracles
    principal
    bool
)

;; Yield instrument metadata
(define-map yield-instruments
    {instrument-id: (string-ascii 32)}
    {
        name: (string-ascii 64),
        base-yield: uint,
        risk-factor: uint,
        active: bool
    }
)

;; public functions
;;

;; Initialize contract with oracle
(define-public (initialize (oracle principal))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (var-set oracle-address (some oracle))
        (map-set authorized-oracles oracle true)
        (ok true)
    )
)

;; Mint RealYield tokens (deposit)
(define-public (mint (amount uint))
    (let
        (
            (sender tx-sender)
            (current-price (try! (get-current-price "REAL-YIELD")))
        )
        (asserts! (not (var-get protocol-paused)) err-not-authorized)
        (asserts! (>= amount min-deposit-amount) err-invalid-amount)

        ;; Update user position
        (match (map-get? user-positions sender)
            existing-position
            (map-set user-positions sender
                {
                    token-balance: (+ (get token-balance existing-position) amount),
                    entry-price: current-price,
                    entry-block: block-height,
                    accumulated-yield: (get accumulated-yield existing-position)
                }
            )
            (map-set user-positions sender
                {
                    token-balance: amount,
                    entry-price: current-price,
                    entry-block: block-height,
                    accumulated-yield: u0
                }
            )
        )

        ;; Mint tokens
        (try! (ft-mint? real-yield-token amount sender))

        ;; Update TVL
        (var-set total-value-locked (+ (var-get total-value-locked) amount))

        (ok amount)
    )
)

;; Burn RealYield tokens (withdrawal)
(define-public (burn (amount uint))
    (let
        (
            (sender tx-sender)
            (position (unwrap! (map-get? user-positions sender) err-position-not-found))
            (token-balance (get token-balance position))
        )
        (asserts! (not (var-get protocol-paused)) err-not-authorized)
        (asserts! (>= token-balance amount) err-insufficient-balance)
        (asserts! (> amount u0) err-invalid-amount)

        ;; Calculate and distribute pending yield (unwrap since it always succeeds)
        (unwrap-panic (distribute-yield sender))

        ;; Burn tokens
        (try! (ft-burn? real-yield-token amount sender))

        ;; Update user position
        (map-set user-positions sender
            (merge position {token-balance: (- token-balance amount)})
        )

        ;; Update TVL
        (var-set total-value-locked (- (var-get total-value-locked) amount))

        (ok amount)
    )
)

;; Update price feed (oracle function)
(define-public (update-price-feed (asset-id (string-ascii 32)) (new-price uint))
    (let
        (
            (caller tx-sender)
            (inflation-rate (var-get base-inflation-rate))
            (adjusted-price (calculate-inflation-adjusted-price new-price inflation-rate))
        )
        (asserts! (is-authorized-oracle caller) err-not-authorized)
        (asserts! (> new-price u0) err-invalid-price)

        (map-set price-feeds
            {asset-id: asset-id}
            {
                price: new-price,
                last-update-block: block-height,
                inflation-adjusted-price: adjusted-price
            }
        )

        (ok true)
    )
)

;; Claim accumulated yield
(define-public (claim-yield)
    (let
        (
            (sender tx-sender)
            (position (unwrap! (map-get? user-positions sender) err-position-not-found))
        )
        (asserts! (not (var-get protocol-paused)) err-not-authorized)

        ;; Distribute and update yield (unwrap since it always succeeds)
        (unwrap-panic (distribute-yield sender))

        (let
            (
                (updated-position (unwrap! (map-get? user-positions sender) err-position-not-found))
                (yield-amount (get accumulated-yield updated-position))
            )
            (asserts! (> yield-amount u0) err-invalid-amount)

            ;; Mint yield tokens
            (try! (ft-mint? real-yield-token yield-amount sender))

            ;; Reset accumulated yield
            (map-set user-positions sender
                (merge updated-position {accumulated-yield: u0})
            )

            (ok yield-amount)
        )
    )
)

;; Add new yield instrument
(define-public (add-yield-instrument
    (instrument-id (string-ascii 32))
    (name (string-ascii 64))
    (base-yield uint)
    (risk-factor uint))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)

        (map-set yield-instruments
            {instrument-id: instrument-id}
            {
                name: name,
                base-yield: base-yield,
                risk-factor: risk-factor,
                active: true
            }
        )

        (ok true)
    )
)

;; Update base inflation rate
(define-public (update-inflation-rate (new-rate uint))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (var-set base-inflation-rate new-rate)
        (ok true)
    )
)

;; Update yield rate
(define-public (update-yield-rate (new-rate uint))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (var-set current-yield-rate new-rate)
        (ok true)
    )
)

;; Authorize oracle
(define-public (authorize-oracle (oracle principal))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (map-set authorized-oracles oracle true)
        (ok true)
    )
)

;; Revoke oracle authorization
(define-public (revoke-oracle (oracle principal))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (map-delete authorized-oracles oracle)
        (ok true)
    )
)

;; Pause protocol
(define-public (pause-protocol)
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (var-set protocol-paused true)
        (ok true)
    )
)

;; Unpause protocol
(define-public (unpause-protocol)
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (var-set protocol-paused false)
        (ok true)
    )
)

;; read only functions
;;

;; Get user position
(define-read-only (get-user-position (user principal))
    (ok (map-get? user-positions user))
)

;; Get current price for an asset
(define-read-only (get-current-price (asset-id (string-ascii 32)))
    (match (map-get? price-feeds {asset-id: asset-id})
        price-data
        (if (is-price-fresh (get last-update-block price-data))
            (ok (get price price-data))
            err-stale-price
        )
        err-oracle-not-found
    )
)

;; Get inflation-adjusted price
(define-read-only (get-inflation-adjusted-price (asset-id (string-ascii 32)))
    (match (map-get? price-feeds {asset-id: asset-id})
        price-data
        (if (is-price-fresh (get last-update-block price-data))
            (ok (get inflation-adjusted-price price-data))
            err-stale-price
        )
        err-oracle-not-found
    )
)

;; Get total value locked
(define-read-only (get-total-value-locked)
    (ok (var-get total-value-locked))
)

;; Get user token balance
(define-read-only (get-balance (user principal))
    (ok (ft-get-balance real-yield-token user))
)

;; Get current yield rate
(define-read-only (get-current-yield-rate)
    (ok (var-get current-yield-rate))
)

;; Get inflation rate
(define-read-only (get-inflation-rate)
    (ok (var-get base-inflation-rate))
)

;; Check if oracle is authorized
(define-read-only (is-authorized-oracle (oracle principal))
    (default-to false (map-get? authorized-oracles oracle))
)

;; Get yield instrument details
(define-read-only (get-yield-instrument (instrument-id (string-ascii 32)))
    (ok (map-get? yield-instruments {instrument-id: instrument-id}))
)

;; Calculate pending yield for a user
(define-read-only (calculate-pending-yield (user principal))
    (match (map-get? user-positions user)
        position
        (let
            (
                (token-balance (get token-balance position))
                (entry-block (get entry-block position))
                (blocks-elapsed (- block-height entry-block))
                (yield-rate (var-get current-yield-rate))
            )
            (ok (/ (* (* token-balance yield-rate) blocks-elapsed) u52560000)) ;; Assuming ~52560 blocks per year
        )
        (ok u0)
    )
)

;; Get protocol status
(define-read-only (is-protocol-paused)
    (ok (var-get protocol-paused))
)

;; private functions
;;

;; Check if price is fresh
(define-private (is-price-fresh (last-update uint))
    (<= (- block-height last-update) price-staleness-threshold)
)

;; Calculate inflation-adjusted price
(define-private (calculate-inflation-adjusted-price (base-price uint) (inflation-rate uint))
    (let
        (
            (adjustment (/ (* base-price inflation-rate) u10000))
        )
        (+ base-price adjustment)
    )
)

;; Distribute yield to user
(define-private (distribute-yield (user principal))
    (let
        (
            (position-data (map-get? user-positions user))
        )
        (match position-data
            position
            (let
                (
                    (pending-yield (unwrap-panic (calculate-pending-yield user)))
                    (current-accumulated (get accumulated-yield position))
                )
                (begin
                    (map-set user-positions user
                        (merge position
                            {
                                accumulated-yield: (+ current-accumulated pending-yield),
                                entry-block: block-height
                            }
                        )
                    )
                    (ok pending-yield)
                )
            )
            (ok u0)
        )
    )
)

;; Token name (SIP-010 compatible)
(define-read-only (get-name)
    (ok "RealYield Token")
)

;; Token symbol (SIP-010 compatible)
(define-read-only (get-symbol)
    (ok "RYT")
)

;; Token decimals (SIP-010 compatible)
(define-read-only (get-decimals)
    (ok u6)
)

;; Total supply (SIP-010 compatible)
(define-read-only (get-total-supply)
    (ok (ft-get-supply real-yield-token))
)

;; Token URI (SIP-010 compatible)
(define-read-only (get-token-uri)
    (ok (some u"https://realyield.protocol/metadata.json"))
)
