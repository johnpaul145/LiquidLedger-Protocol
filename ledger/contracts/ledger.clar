 ;; LiquidLedger Protocol - Receivables Liquidity Network
;; A decentralized accounts receivable financing platform on Stacks

;; Constants
(define-constant protocol-administrator tx-sender)
(define-constant err-admin-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-exists (err u102))
(define-constant err-unauthorized (err u103))
(define-constant err-invalid-amount (err u104))
(define-constant err-already-financed (err u105))
(define-constant err-not-financed (err u106))
(define-constant err-already-settled (err u107))
(define-constant err-expired (err u108))
(define-constant err-not-expired (err u109))
(define-constant err-insufficient-balance (err u110))

;; Data Variables
(define-data-var receivable-counter uint u0)
(define-data-var protocol-commission-bps uint u250) ;; 2.5% in basis points (250/10000)

;; Data Maps
(define-map receivables
    uint
    {
        creditor: principal,
        debtor: principal,
        principal-value: uint,
        haircut-bps: uint, ;; in basis points (e.g., 500 = 5%)
        liquidity-amount: uint,
        commitment-horizon: uint,
        maturity-horizon: uint,
        liquidity-provider: (optional principal),
        state: (string-ascii 20), ;; "available", "financed", "settled", "defaulted"
        origination-height: uint
    }
)

(define-map creditor-receivables
    principal
    (list 100 uint)
)

(define-map provider-positions
    principal
    (list 100 uint)
)

;; Read-only functions

(define-read-only (get-receivable (receivable-id uint))
    (map-get? receivables receivable-id)
)

(define-read-only (get-creditor-receivables (creditor principal))
    (default-to (list) (map-get? creditor-receivables creditor))
)

(define-read-only (get-provider-positions (provider principal))
    (default-to (list) (map-get? provider-positions provider))
)

(define-read-only (get-protocol-commission-bps)
    (ok (var-get protocol-commission-bps))
)

(define-read-only (calculate-liquidity-amount (principal-value uint) (haircut-bps uint))
    (let
        (
            (haircut (/ (* principal-value haircut-bps) u10000))
        )
        (ok (- principal-value haircut))
    )
)

;; Public functions

(define-public (originate-receivable 
    (debtor principal)
    (principal-value uint)
    (haircut-bps uint)
    (commitment-horizon uint)
    (maturity-horizon uint)
)
    (let
        (
            (receivable-id (+ (var-get receivable-counter) u1))
            (liquidity-amount (unwrap! (calculate-liquidity-amount principal-value haircut-bps) err-invalid-amount))
            (creditor-portfolio (get-creditor-receivables tx-sender))
        )
        (asserts! (> principal-value u0) err-invalid-amount)
        (asserts! (< haircut-bps u10000) err-invalid-amount)
        (asserts! (> commitment-horizon block-height) err-expired)
        (asserts! (> maturity-horizon commitment-horizon) err-invalid-amount)
        
        (map-set receivables receivable-id
            {
                creditor: tx-sender,
                debtor: debtor,
                principal-value: principal-value,
                haircut-bps: haircut-bps,
                liquidity-amount: liquidity-amount,
                commitment-horizon: commitment-horizon,
                maturity-horizon: maturity-horizon,
                liquidity-provider: none,
                state: "available",
                origination-height: block-height
            }
        )
        
        (map-set creditor-receivables tx-sender (unwrap! (as-max-len? (append creditor-portfolio receivable-id) u100) err-invalid-amount))
        (var-set receivable-counter receivable-id)
        (ok receivable-id)
    )
)

(define-public (provide-liquidity (receivable-id uint))
    (let
        (
            (receivable (unwrap! (get-receivable receivable-id) err-not-found))
            (liquidity-amount (get liquidity-amount receivable))
            (creditor (get creditor receivable))
            (provider-portfolio (get-provider-positions tx-sender))
        )
        (asserts! (is-eq (get state receivable) "available") err-already-financed)
        (asserts! (<= block-height (get commitment-horizon receivable)) err-expired)
        
        ;; Transfer STX from liquidity provider to creditor
        (try! (stx-transfer? liquidity-amount tx-sender creditor))
        
        ;; Update receivable
        (map-set receivables receivable-id
            (merge receivable {
                liquidity-provider: (some tx-sender),
                state: "financed"
            })
        )
        
        ;; Track provider's position
        (map-set provider-positions tx-sender 
            (unwrap! (as-max-len? (append provider-portfolio receivable-id) u100) err-invalid-amount))
        
        (ok true)
    )
)

(define-public (settle-receivable (receivable-id uint))
    (let
        (
            (receivable (unwrap! (get-receivable receivable-id) err-not-found))
            (principal-value (get principal-value receivable))
            (provider (unwrap! (get liquidity-provider receivable) err-not-financed))
            (protocol-commission (/ (* principal-value (var-get protocol-commission-bps)) u10000))
            (provider-settlement (- principal-value protocol-commission))
        )
        (asserts! (is-eq (get state receivable) "financed") err-already-settled)
        (asserts! (or (is-eq tx-sender (get debtor receivable)) (is-eq tx-sender (get creditor receivable))) err-unauthorized)
        
        ;; Transfer settlement to liquidity provider
        (try! (stx-transfer? provider-settlement tx-sender provider))
        
        ;; Transfer protocol commission to administrator
        (try! (stx-transfer? protocol-commission tx-sender protocol-administrator))
        
        ;; Update receivable state
        (map-set receivables receivable-id
            (merge receivable {
                state: "settled"
            })
        )
        
        (ok true)
    )
)

(define-public (declare-default (receivable-id uint))
    (let
        (
            (receivable (unwrap! (get-receivable receivable-id) err-not-found))
        )
        (asserts! (is-eq tx-sender protocol-administrator) err-admin-only)
        (asserts! (is-eq (get state receivable) "financed") err-not-financed)
        (asserts! (> block-height (get maturity-horizon receivable)) err-not-expired)
        
        (map-set receivables receivable-id
            (merge receivable {
                state: "defaulted"
            })
        )
        
        (ok true)
    )
)

(define-public (revoke-receivable (receivable-id uint))
    (let
        (
            (receivable (unwrap! (get-receivable receivable-id) err-not-found))
        )
        (asserts! (is-eq tx-sender (get creditor receivable)) err-unauthorized)
        (asserts! (is-eq (get state receivable) "available") err-already-financed)
        
        (map-set receivables receivable-id
            (merge receivable {
                state: "revoked"
            })
        )
        
        (ok true)
    )
)

;; Admin functions

(define-public (adjust-protocol-commission (new-commission uint))
    (begin
        (asserts! (is-eq tx-sender protocol-administrator) err-admin-only)
        (asserts! (< new-commission u10000) err-invalid-amount)
        (var-set protocol-commission-bps new-commission)
        (ok true)
    )
)