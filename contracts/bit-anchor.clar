;; Title: BitAnchor Protocol
;; Summary: Next-generation Bitcoin-backed synthetic USD protocol on Stacks
;; Description: BitAnchor revolutionizes DeFi by creating a trustless bridge between 
;;              Bitcoin's store of value and dollar-denominated digital assets. Through 
;;              sophisticated over-collateralization mechanics and real-time price oracles,
;;              users can unlock Bitcoin's liquidity without selling their holdings.
;;              Built on Stacks for native Bitcoin settlement with enterprise-grade
;;              risk management, automated liquidation engines, and yield-optimized
;;              interest models for institutional and retail participants.

;; ERROR CODES & PROTOCOL CONSTANTS

;; Core error definitions for robust error handling
(define-constant ERR-NOT-AUTHORIZED (err u1000))
(define-constant ERR-INSUFFICIENT-COLLATERAL (err u1001))
(define-constant ERR-POSITION-NOT-FOUND (err u1002))
(define-constant ERR-UNDERCOLLATERALIZED (err u1003))
(define-constant ERR-MINIMUM-LOAN-REQUIRED (err u1004))
(define-constant ERR-INSUFFICIENT-DEBT (err u1005))
(define-constant ERR-PRICE-EXPIRED (err u1006))
(define-constant ERR-PROTOCOL-PAUSED (err u1007))
(define-constant ERR-INVALID-AMOUNT (err u1008))
(define-constant ERR-NO-PRICE-DATA (err u1009))

;; PROTOCOL PARAMETERS & RISK MANAGEMENT

;; Collateralization and liquidation risk parameters
(define-constant COLLATERAL-RATIO u150) ;; 150% minimum collateral ratio (1.5x)
(define-constant LIQUIDATION-THRESHOLD u120) ;; 120% liquidation threshold
(define-constant LIQUIDATION-PENALTY u10) ;; 10% liquidation penalty

;; Loan and pricing validation parameters
(define-constant MINIMUM_LOAN_AMOUNT u100000000) ;; 100 synthetic USD (8 decimals)
(define-constant PRICE_EXPIRY u86400) ;; 24-hour price feed validity window

;; Dynamic interest rate model parameters
(define-constant INTEREST_RATE_PER_BLOCK u5) ;; 0.0005% per block (~10% APR)
(define-constant INTEREST_RATE_DENOMINATOR u1000000) ;; Interest precision multiplier

;; PROTOCOL STATE MANAGEMENT

;; Administrative control variables
(define-data-var protocol-owner principal tx-sender)
(define-data-var protocol-paused bool false)

;; Global financial state tracking
(define-data-var total-debt uint u0) ;; Total synthetic USD debt outstanding
(define-data-var total-collateral uint u0) ;; Total Bitcoin collateral locked
(define-data-var stability-fee uint u0) ;; Accumulated protocol revenue
(define-data-var last-accrual-block uint stacks-block-height) ;; Interest calculation checkpoint

;; Oracle price feed management
(define-data-var btc-price-in-usd (optional {
    price: uint,
    timestamp: uint,
}) none)

;; Real-time BTC/USD price data

;; Testing and development utilities
(define-data-var current-time uint u0) ;; Mock timestamp for testing

;; DATA STRUCTURES & TOKEN DEFINITIONS

;; Individual user position tracking with interest accrual
(define-map positions
    principal
    {
        collateral: uint, ;; Bitcoin collateral amount (satoshis)
        debt: uint, ;; Synthetic USD debt amount
        last-update-block: uint, ;; Block height for interest calculation
    }
)

;; Synthetic USD fungible token implementation
(define-fungible-token bitanchor-usd)

;; ADMINISTRATIVE & GOVERNANCE FUNCTIONS

;; Transfer protocol ownership with authorization check
(define-public (set-protocol-owner (new-owner principal))
    (begin
        (asserts! (is-eq tx-sender (var-get protocol-owner)) ERR-NOT-AUTHORIZED)
        (ok (var-set protocol-owner new-owner))
    )
)

;; Emergency protocol pause mechanism for crisis management
(define-public (pause-protocol (paused bool))
    (begin
        (asserts! (is-eq tx-sender (var-get protocol-owner)) ERR-NOT-AUTHORIZED)
        (ok (var-set protocol-paused paused))
    )
)

;; Update Bitcoin price feed from authorized oracle
(define-public (update-btc-price
        (price uint)
        (timestamp uint)
    )
    (begin
        (asserts! (is-eq tx-sender (var-get protocol-owner)) ERR-NOT-AUTHORIZED)
        (asserts! (> price u0) ERR-INVALID-AMOUNT)
        (var-set btc-price-in-usd
            (some {
                price: price,
                timestamp: timestamp,
            })
        )
        (ok true)
    )
)

;; Development utility for timestamp manipulation in testing
(define-public (set-current-time (time uint))
    (begin
        (asserts! (is-eq tx-sender (var-get protocol-owner)) ERR-NOT-AUTHORIZED)
        (ok (var-set current-time time))
    )
)

;; CORE UTILITY & CALCULATION FUNCTIONS

;; Calculate USD value of Bitcoin collateral at current price
(define-private (collateral-value
        (collateral-amount uint)
        (price uint)
    )
    (* collateral-amount price)
)

;; Determine minimum collateral required for debt amount
(define-private (required-collateral
        (debt-amount uint)
        (price uint)
    )
    (/ (* debt-amount COLLATERAL-RATIO) (/ price u100))
)

;; Validate position safety against liquidation threshold
(define-private (is-position-safe
        (user principal)
        (btc-price uint)
    )
    (let (
            (position (unwrap! (map-get? positions user) false))
            (debt (get debt position))
            (collateral (get collateral position))
            (collateral-value-usd (collateral-value collateral btc-price))
            (min-collateral-value-usd (/ (* debt COLLATERAL-RATIO) u100))
        )
        (>= collateral-value-usd min-collateral-value-usd)
    )
)

;; Calculate compound interest over specified block period
(define-private (calculate-interest
        (debt uint)
        (blocks-passed uint)
    )
    (/ (* debt (* blocks-passed INTEREST_RATE_PER_BLOCK))
        INTEREST_RATE_DENOMINATOR
    )
)

;; INTEREST ACCRUAL & FINANCIAL MATHEMATICS

;; Accrue interest globally across entire protocol
(define-private (accrue-global-interest)
    (let (
            (current-block stacks-block-height)
            (last-block (var-get last-accrual-block))
            (blocks-passed (- current-block last-block))
            (total-system-debt (var-get total-debt))
            (interest-accrued (calculate-interest total-system-debt blocks-passed))
        )
        (begin
            (if (> blocks-passed u0)
                (begin
                    (var-set stability-fee
                        (+ (var-get stability-fee) interest-accrued)
                    )
                    (var-set total-debt (+ total-system-debt interest-accrued))
                    (var-set last-accrual-block current-block)
                )
                false
            )
            true
        )
    )
)

;; Accrue interest for individual user position
(define-private (accrue-position-interest (user principal))
    (let (
            (position (unwrap! (map-get? positions user) {
                debt: u0,
                collateral: u0,
                last-update-block: stacks-block-height,
            }))
            (debt (get debt position))
            (collateral (get collateral position))
            (last-update (get last-update-block position))
            (blocks-passed (- stacks-block-height last-update))
            (interest-accrued (calculate-interest debt blocks-passed))
            (new-debt (+ debt interest-accrued))
            (updated-position {
                collateral: collateral,
                debt: new-debt,
                last-update-block: stacks-block-height,
            })
        )
        (begin
            (if (> blocks-passed u0)
                (map-set positions user updated-position)
                false
            )
            updated-position
        )
    )
)

;; PRICE ORACLE & DATA VALIDATION

;; Retrieve current Bitcoin price with staleness validation
(define-read-only (get-current-price)
    (match (var-get btc-price-in-usd)
        price-data (let (
                (price (get price price-data))
                (timestamp (get timestamp price-data))
                (current-timestamp (var-get current-time))
            )
            (if (>= (- current-timestamp timestamp) PRICE_EXPIRY)
                ERR-PRICE-EXPIRED
                (if (<= price u0)
                    ERR-PRICE-EXPIRED
                    (ok price)
                )
            )
        )
        ERR-NO-PRICE-DATA
    )
)

;; CORE PROTOCOL FUNCTIONS - POSITION MANAGEMENT

;; Create new collateralized debt position or expand existing one
(define-public (create-position
        (btc-amount uint)
        (stable-amount uint)
    )
    (begin
        (asserts! (not (var-get protocol-paused)) ERR-PROTOCOL-PAUSED)
        (asserts! (>= btc-amount u0) ERR-INVALID-AMOUNT)
        (asserts! (>= stable-amount MINIMUM_LOAN_AMOUNT)
            ERR-MINIMUM-LOAN-REQUIRED
        )
        ;; Retrieve validated Bitcoin price from oracle
        (let (
                (btc-price (try! (get-current-price)))
                (user tx-sender)
                (existing-position (map-get? positions user))
            )
            (begin
                ;; Update global interest calculations
                (accrue-global-interest)
                ;; Handle existing position updates or create new position
                (let ((current-position (if (is-some existing-position)
                        (accrue-position-interest user)
                        {
                            collateral: u0,
                            debt: u0,
                            last-update-block: stacks-block-height,
                        }
                    )))
                    ;; Calculate new position parameters
                    (let (
                            (old-collateral (get collateral current-position))
                            (old-debt (get debt current-position))
                            (new-collateral (+ old-collateral btc-amount))
                            (new-debt (+ old-debt stable-amount))
                            (min-required-collateral (required-collateral new-debt btc-price))
                        )
                        (begin
                            ;; Enforce collateralization requirements
                            (asserts!
                                (>= (collateral-value new-collateral btc-price)
                                    min-required-collateral
                                )
                                ERR-INSUFFICIENT-COLLATERAL
                            )
                            ;; Update user position in storage
                            (map-set positions user {
                                collateral: new-collateral,
                                debt: new-debt,
                                last-update-block: stacks-block-height,
                            })
                            ;; Update global protocol metrics
                            (var-set total-collateral
                                (+ (var-get total-collateral) btc-amount)
                            )
                            (var-set total-debt
                                (+ (var-get total-debt) stable-amount)
                            )
                            ;; Mint synthetic USD tokens to user
                            (ft-mint? bitanchor-usd stable-amount user)
                        )
                    )
                )
            )
        )
    )
)

;; Add additional Bitcoin collateral to existing position
(define-public (add-collateral (btc-amount uint))
    (let (
            (user tx-sender)
            (position (unwrap! (map-get? positions user) ERR-POSITION-NOT-FOUND))
        )
        (begin
            (asserts! (not (var-get protocol-paused)) ERR-PROTOCOL-PAUSED)
            (asserts! (> btc-amount u0) ERR-INVALID-AMOUNT)
            ;; Process interest accruals
            (accrue-global-interest)
            ;; Update position with accumulated interest
            (let (
                    (updated-position (accrue-position-interest user))
                    (new-debt (get debt updated-position))
                    (current-collateral (get collateral updated-position))
                    (new-collateral (+ current-collateral btc-amount))
                )
                (begin
                    ;; Store updated position with additional collateral
                    (map-set positions user {
                        collateral: new-collateral,
                        debt: new-debt,
                        last-update-block: stacks-block-height,
                    })
                    ;; Update global collateral tracking
                    (var-set total-collateral
                        (+ (var-get total-collateral) btc-amount)
                    )
                    (ok true)
                )
            )
        )
    )
)

;; Repay synthetic USD debt and potentially close position
(define-public (repay-debt (amount uint))
    (let (
            (user tx-sender)
            (position (unwrap! (map-get? positions user) ERR-POSITION-NOT-FOUND))
        )
        (begin
            (asserts! (not (var-get protocol-paused)) ERR-PROTOCOL-PAUSED)
            (asserts! (> amount u0) ERR-INVALID-AMOUNT)
            ;; Process global interest calculations
            (accrue-global-interest)
            ;; Update position with accrued interest charges
            (let (
                    (updated-position (accrue-position-interest user))
                    (current-debt (get debt updated-position))
                    (collateral (get collateral updated-position))
                    (repay-amount (if (> amount current-debt)
                        current-debt
                        amount
                    ))
                    (new-debt (- current-debt repay-amount))
                )
                (begin
                    (asserts! (<= repay-amount current-debt)
                        ERR-INSUFFICIENT-DEBT
                    )
                    ;; Burn synthetic USD tokens from user balance
                    (try! (ft-burn? bitanchor-usd repay-amount user))
                    ;; Handle position closure or partial repayment
                    (if (is-eq new-debt u0)
                        ;; Complete repayment - close position and release collateral
                        (begin
                            (map-delete positions user)
                            (var-set total-collateral
                                (- (var-get total-collateral) collateral)
                            )
                        )
                        ;; Partial repayment - update position
                        (map-set positions user {
                            collateral: collateral,
                            debt: new-debt,
                            last-update-block: stacks-block-height,
                        })
                    )
                    ;; Update global debt tracking
                    (var-set total-debt (- (var-get total-debt) repay-amount))
                    (ok true)
                )
            )
        )
    )
)

;; Withdraw Bitcoin collateral while maintaining safe collateralization
(define-public (withdraw-collateral (btc-amount uint))
    (begin
        (asserts! (not (var-get protocol-paused)) ERR-PROTOCOL-PAUSED)
        (asserts! (> btc-amount u0) ERR-INVALID-AMOUNT)
        ;; Retrieve current Bitcoin price for validation
        (let (
                (btc-price (try! (get-current-price)))
                (user tx-sender)
            )
            (begin
                ;; Process interest accruals
                (accrue-global-interest)
                ;; Update position with accumulated interest
                (let (
                        (updated-position (accrue-position-interest user))
                        (current-debt (get debt updated-position))
                        (current-collateral (get collateral updated-position))
                        (new-collateral (- current-collateral btc-amount))
                        (min-required-collateral (required-collateral current-debt btc-price))
                    )
                    (begin
                        ;; Validate withdrawal limits and collateralization safety
                        (asserts! (<= btc-amount current-collateral)
                            ERR-INSUFFICIENT-COLLATERAL
                        )
                        (asserts!
                            (>= (collateral-value new-collateral btc-price)
                                min-required-collateral
                            )
                            ERR-UNDERCOLLATERALIZED
                        )
                        ;; Update position with reduced collateral
                        (map-set positions user {
                            collateral: new-collateral,
                            debt: current-debt,
                            last-update-block: stacks-block-height,
                        })
                        ;; Update global collateral tracking
                        (var-set total-collateral
                            (- (var-get total-collateral) btc-amount)
                        )
                        (ok true)
                    )
                )
            )
        )
    )
)

;; Liquidate undercollateralized position with penalty mechanism
(define-public (liquidate-position (user principal))
    (begin
        (asserts! (not (var-get protocol-paused)) ERR-PROTOCOL-PAUSED)
        (let (
                (position (unwrap! (map-get? positions user) ERR-POSITION-NOT-FOUND))
                (liquidator tx-sender)
            )
            (begin
                (asserts! (not (is-eq user liquidator)) ERR-NOT-AUTHORIZED)
                ;; Retrieve current Bitcoin price for liquidation calculation
                (let ((btc-price (try! (get-current-price))))
                    (begin
                        ;; Process interest accruals before liquidation
                        (accrue-global-interest)
                        ;; Update position with final interest charges
                        (let (
                                (updated-position (accrue-position-interest user))
                                (debt (get debt updated-position))
                                (collateral (get collateral updated-position))
                                (collateral-value-usd (collateral-value collateral btc-price))
                                (min-safety-value (/ (* debt LIQUIDATION-THRESHOLD) u100))
                            )
                            (begin
                                ;; Verify position qualifies for liquidation
                                (asserts!
                                    (< collateral-value-usd min-safety-value)
                                    ERR-NOT-AUTHORIZED
                                )
                                ;; Liquidator covers outstanding debt
                                (try! (ft-burn? bitanchor-usd debt liquidator))
                                ;; Calculate liquidation penalty and distribute rewards
                                (let (
                                        (liquidation-bonus (/ (* collateral LIQUIDATION-PENALTY)
                                            u100
                                        ))
                                        (liquidator-collateral (- collateral liquidation-bonus))
                                    )
                                    (begin
                                        ;; Update global protocol metrics
                                        (var-set total-collateral
                                            (- (var-get total-collateral)
                                                collateral
                                            ))
                                        (var-set total-debt
                                            (- (var-get total-debt) debt)
                                        )
                                        ;; Remove liquidated position from storage
                                        (map-delete positions user)
                                        ;; Add liquidation penalty to protocol revenue
                                        (var-set stability-fee
                                            (+ (var-get stability-fee)
                                                liquidation-bonus
                                            ))
                                        (ok true)
                                    )
                                )
                            )
                        )
                    )
                )
            )
        )
    )
)

;; READ-ONLY QUERY & ANALYTICS FUNCTIONS

;; Retrieve complete user position information
(define-read-only (get-position (user principal))
    (map-get? positions user)
)

;; Calculate current collateralization ratio for position
(define-read-only (get-collateralization-ratio (user principal))
    (match (map-get? positions user)
        position (match (var-get btc-price-in-usd)
            price-data (let (
                    (price (get price price-data))
                    (collateral (get collateral position))
                    (debt (get debt position))
                )
                (if (is-eq debt u0)
                    none
                    (some (/ (* (collateral-value collateral price) u100) debt))
                )
            )
            none
        )
        none
    )
)

;; Get comprehensive protocol statistics and metrics
(define-read-only (get-protocol-stats)
    {
        total-debt: (var-get total-debt),
        total-collateral: (var-get total-collateral),
        stability-fee: (var-get stability-fee),
        protocol-paused: (var-get protocol-paused),
        btc-price: (var-get btc-price-in-usd),
    }
)

;; CONTRACT INITIALIZATION & DEPLOYMENT

;; Initialize protocol ownership to contract deployer
(define-private (set-contract-owner)
    (var-set protocol-owner tx-sender)
)

;; Execute contract initialization sequence
(set-contract-owner)
