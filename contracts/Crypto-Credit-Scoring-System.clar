(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-INVALID-SCORE (err u101))
(define-constant ERR-USER-NOT-FOUND (err u102))
(define-constant ERR-INVALID-AMOUNT (err u103))
(define-constant ERR-ALREADY-DECAYED (err u104))
(define-constant ERR-EMPTY-HISTORY (err u105))

(define-data-var admin principal tx-sender)
(define-data-var min-stake-amount uint u1000)
(define-data-var min-payment-amount uint u100)
(define-data-var decay-rate uint u5)
(define-data-var decay-threshold uint u1000)

(define-map user-scores
    principal
    {
        credit-score: uint,
        total-payments: uint,
        stake-amount: uint,
        payment-history: (list 10 uint),
        last-update: uint,
    }
)

(define-map staking-data
    principal
    {
        amount: uint,
        start-time: uint,
        duration: uint,
    }
)

(define-map score-history
    {
        user: principal,
        timestamp: uint,
    }
    {
        score: uint,
        reason: (string-ascii 50),
    }
)

(define-map user-history-count
    principal
    { total-entries: uint }
)

(define-read-only (calculate-decay (user principal))
    (match (map-get? user-scores user)
        score-data (let (
                (current-score (get credit-score score-data))
                (last-update (get last-update score-data))
                (blocks-passed (- burn-block-height last-update))
                (decay-periods (/ blocks-passed (var-get decay-threshold)))
                (decay-amount (* decay-periods (var-get decay-rate)))
            )
            (ok {
                current-score: current-score,
                decay-amount: decay-amount,
                new-score: (if (> current-score decay-amount)
                    (- current-score decay-amount)
                    u0
                ),
            })
        )
        (err ERR-USER-NOT-FOUND)
    )
)

(define-read-only (get-credit-score (user principal))
    (match (calculate-decay user)
        decay-info (ok (get new-score decay-info))
        error
        error
    )
)

(define-read-only (get-user-data (user principal))
    (match (map-get? user-scores user)
        score-data (ok score-data)
        (err ERR-USER-NOT-FOUND)
    )
)

(define-private (record-score-change
        (user principal)
        (new-score uint)
        (reason (string-ascii 50))
    )
    (let (
            (current-time burn-block-height)
            (history-count (default-to { total-entries: u0 } (map-get? user-history-count user)))
            (new-count (+ (get total-entries history-count) u1))
        )
        (begin
            (map-set score-history {
                user: user,
                timestamp: current-time,
            } {
                score: new-score,
                reason: reason,
            })
            (map-set user-history-count user { total-entries: new-count })
        )
    )
)

(define-read-only (get-score-history
        (user principal)
        (timestamp uint)
    )
    (match (map-get? score-history {
        user: user,
        timestamp: timestamp,
    })
        history-entry (ok history-entry)
        (err ERR-USER-NOT-FOUND)
    )
)

(define-read-only (get-history-count (user principal))
    (match (map-get? user-history-count user)
        count-data (ok (get total-entries count-data))
        (ok u0)
    )
)

(define-public (initialize-user)
    (let ((initial-data {
            credit-score: u500,
            total-payments: u0,
            stake-amount: u0,
            payment-history: (list),
            last-update: burn-block-height,
        }))
        (begin
            (record-score-change tx-sender u500 "Initial")
            (ok (map-set user-scores tx-sender initial-data))
        )
    )
)

(define-public (record-payment (amount uint))
    (let (
            (user-data (unwrap! (map-get? user-scores tx-sender) (err ERR-USER-NOT-FOUND)))
            (current-score (get credit-score user-data))
            (payment-history (get payment-history user-data))
            (new-score (+ current-score u10))
        )
        (if (< amount (var-get min-payment-amount))
            (err ERR-INVALID-AMOUNT)
            (begin
                (record-score-change tx-sender new-score "Payment")
                (ok (map-set user-scores tx-sender
                    (merge user-data {
                        credit-score: new-score,
                        total-payments: (+ (get total-payments user-data) u1),
                        payment-history: (unwrap-panic (as-max-len? (append payment-history amount) u10)),
                        last-update: burn-block-height,
                    })
                ))
            )
        )
    )
)

(define-public (stake-tokens
        (amount uint)
        (duration uint)
    )
    (let (
            (user-data (unwrap! (map-get? user-scores tx-sender) (err ERR-USER-NOT-FOUND)))
            (current-score (get credit-score user-data))
        )
        (if (< amount (var-get min-stake-amount))
            (err ERR-INVALID-AMOUNT)
            (ok (map-set staking-data tx-sender {
                amount: amount,
                start-time: burn-block-height,
                duration: duration,
            }))
        )
    )
)

(define-public (update-credit-score
        (user principal)
        (new-score uint)
    )
    (if (is-eq tx-sender (var-get admin))
        (if (and (>= new-score u0) (<= new-score u1000))
            (match (map-get? user-scores user)
                score-data (begin
                    (record-score-change user new-score "Admin")
                    (ok (map-set user-scores user
                        (merge score-data {
                            credit-score: new-score,
                            last-update: burn-block-height,
                        })
                    ))
                )
                (err ERR-USER-NOT-FOUND)
            )
            (err ERR-INVALID-SCORE)
        )
        (err ERR-NOT-AUTHORIZED)
    )
)

(define-public (set-min-stake-amount (amount uint))
    (if (is-eq tx-sender (var-get admin))
        (ok (var-set min-stake-amount amount))
        (err ERR-NOT-AUTHORIZED)
    )
)

(define-public (set-min-payment-amount (amount uint))
    (if (is-eq tx-sender (var-get admin))
        (ok (var-set min-payment-amount amount))
        (err ERR-NOT-AUTHORIZED)
    )
)

(define-public (apply-decay (user principal))
    (let (
            (decay-info (unwrap! (calculate-decay user) (err ERR-USER-NOT-FOUND)))
            (user-data (unwrap! (map-get? user-scores user) (err ERR-USER-NOT-FOUND)))
            (current-score (get current-score decay-info))
            (new-score (get new-score decay-info))
        )
        (if (is-eq current-score new-score)
            (err ERR-ALREADY-DECAYED)
            (begin
                (record-score-change user new-score "Decay")
                (ok (map-set user-scores user
                    (merge user-data {
                        credit-score: new-score,
                        last-update: burn-block-height,
                    })
                ))
            )
        )
    )
)

(define-public (set-decay-rate (rate uint))
    (if (is-eq tx-sender (var-get admin))
        (ok (var-set decay-rate rate))
        (err ERR-NOT-AUTHORIZED)
    )
)

(define-public (set-decay-threshold (threshold uint))
    (if (is-eq tx-sender (var-get admin))
        (ok (var-set decay-threshold threshold))
        (err ERR-NOT-AUTHORIZED)
    )
)
