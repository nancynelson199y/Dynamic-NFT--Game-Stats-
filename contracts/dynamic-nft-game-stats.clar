;; ;; Update the principal and contract name below to match a valid, deployed NFT trait contract on your network.
;; (use-trait nft-trait 'ST000000000000000000002AMW42H.nft-trait)
;; (impl-trait 'ST000000000000000000002AMW42H.nft-trait)

(define-non-fungible-token game-character uint)

(define-data-var last-token-id uint u0)
(define-data-var contract-owner principal tx-sender)

(define-map token-metadata uint {
    name: (string-ascii 50),
    level: uint,
    experience: uint,
    health: uint,
    attack: uint,
    defense: uint,
    wins: uint,
    losses: uint,
    created-at: uint
})

(define-map token-uri uint (optional (string-ascii 256)))

(define-constant err-owner-only (err u100))
(define-constant err-not-token-owner (err u101))
(define-constant err-token-not-found (err u102))
(define-constant err-invalid-stats (err u103))
(define-constant err-insufficient-experience (err u104))
(define-constant err-max-level-reached (err u105))

(define-read-only (get-last-token-id)
    (ok (var-get last-token-id))
)

(define-read-only (get-token-uri (token-id uint))
    (ok (map-get? token-uri token-id))
)

(define-read-only (get-owner (token-id uint))
    (ok (nft-get-owner? game-character token-id))
)

(define-read-only (get-token-metadata (token-id uint))
    (ok (map-get? token-metadata token-id))
)

(define-read-only (get-character-stats (token-id uint))
    (match (map-get? token-metadata token-id)
        metadata (ok {
            level: (get level metadata),
            experience: (get experience metadata),
            health: (get health metadata),
            attack: (get attack metadata),
            defense: (get defense metadata),
            wins: (get wins metadata),
            losses: (get losses metadata)
        })
        (err err-token-not-found)
    )
)

(define-read-only (calculate-level-up-cost (current-level uint))
    (* current-level u100)
)

(define-read-only (get-character-power (token-id uint))
    (match (map-get? token-metadata token-id)
        metadata (ok (+ 
            (* (get level metadata) u10)
            (get attack metadata)
            (get defense metadata)
            (/ (get health metadata) u10)
        ))
        (err err-token-not-found)
    )
)

(define-public (mint-character (name (string-ascii 50)) (to principal))
    (let (
        (token-id (+ (var-get last-token-id) u1))
    )
        (asserts! (is-eq tx-sender (var-get contract-owner)) err-owner-only)
        (try! (nft-mint? game-character token-id to))
        (map-set token-metadata token-id {
            name: name,
            level: u1,
            experience: u0,
            health: u100,
            attack: u10,
            defense: u10,
            wins: u0,
            losses: u0,
            created-at: stacks-block-height
        })
        (var-set last-token-id token-id)
        (ok token-id)
    )
)

(define-public (transfer (token-id uint) (sender principal) (recipient principal))
    (begin
        (asserts! (is-eq tx-sender sender) err-not-token-owner)
        (nft-transfer? game-character token-id sender recipient)
    )
)

(define-public (set-token-uri (token-id uint) (uri (string-ascii 256)))
    (begin
        (asserts! (is-eq tx-sender (var-get contract-owner)) err-owner-only)
        (asserts! (is-some (nft-get-owner? game-character token-id)) err-token-not-found)
        (ok (map-set token-uri token-id (some uri)))
    )
)

(define-public (gain-experience (token-id uint) (exp-gained uint))
    (let (
        (owner (unwrap! (nft-get-owner? game-character token-id) err-token-not-found))
        (metadata (unwrap! (map-get? token-metadata token-id) err-token-not-found))
        (new-experience (+ (get experience metadata) exp-gained))
    )
        (asserts! (is-eq tx-sender owner) err-not-token-owner)
        (map-set token-metadata token-id (merge metadata {
            experience: new-experience
        }))
        (ok new-experience)
    )
)

(define-public (level-up (token-id uint))
    (let (
        (owner (unwrap! (nft-get-owner? game-character token-id) err-token-not-found))
        (metadata (unwrap! (map-get? token-metadata token-id) err-token-not-found))
        (current-level (get level metadata))
        (current-exp (get experience metadata))
        (level-up-cost (calculate-level-up-cost current-level))
        (new-level (+ current-level u1))
        (remaining-exp (- current-exp level-up-cost))
    )
        (asserts! (is-eq tx-sender owner) err-not-token-owner)
        (asserts! (< current-level u100) err-max-level-reached)
        (asserts! (>= current-exp level-up-cost) err-insufficient-experience)
        (map-set token-metadata token-id (merge metadata {
            level: new-level,
            experience: remaining-exp,
            health: (+ (get health metadata) u20),
            attack: (+ (get attack metadata) u5),
            defense: (+ (get defense metadata) u3)
        }))
        (ok new-level)
    )
)

(define-public (battle-result (attacker-id uint) (defender-id uint) (attacker-wins bool))
    (let (
        (attacker-owner (unwrap! (nft-get-owner? game-character attacker-id) err-token-not-found))
        (defender-owner (unwrap! (nft-get-owner? game-character defender-id) err-token-not-found))
        (attacker-metadata (unwrap! (map-get? token-metadata attacker-id) err-token-not-found))
        (defender-metadata (unwrap! (map-get? token-metadata defender-id) err-token-not-found))
    )
        (asserts! (is-eq tx-sender (var-get contract-owner)) err-owner-only)
        (if attacker-wins
            (begin
                (map-set token-metadata attacker-id (merge attacker-metadata {
                    wins: (+ (get wins attacker-metadata) u1),
                    experience: (+ (get experience attacker-metadata) u50)
                }))
                (map-set token-metadata defender-id (merge defender-metadata {
                    losses: (+ (get losses defender-metadata) u1),
                    experience: (+ (get experience defender-metadata) u10)
                }))
            )
            (begin
                (map-set token-metadata attacker-id (merge attacker-metadata {
                    losses: (+ (get losses attacker-metadata) u1),
                    experience: (+ (get experience attacker-metadata) u10)
                }))
                (map-set token-metadata defender-id (merge defender-metadata {
                    wins: (+ (get wins defender-metadata) u1),
                    experience: (+ (get experience defender-metadata) u50)
                }))
            )
        )
        (ok attacker-wins)
    )
)

(define-public (heal-character (token-id uint) (heal-amount uint))
    (let (
        (owner (unwrap! (nft-get-owner? game-character token-id) err-token-not-found))
        (metadata (unwrap! (map-get? token-metadata token-id) err-token-not-found))
        (current-health (get health metadata))
        (max-health (* (get level metadata) u20))
        (new-health (if (> (+ current-health heal-amount) max-health)
                       max-health
                       (+ current-health heal-amount)))
    )
        (asserts! (is-eq tx-sender owner) err-not-token-owner)
        (map-set token-metadata token-id (merge metadata {
            health: new-health
        }))
        (ok new-health)
    )
)

(define-public (take-damage (token-id uint) (damage uint))
    (let (
        (owner (unwrap! (nft-get-owner? game-character token-id) err-token-not-found))
        (metadata (unwrap! (map-get? token-metadata token-id) err-token-not-found))
        (current-health (get health metadata))
        (defense (get defense metadata))
        (actual-damage (if (> damage defense) (- damage defense) u1))
        (new-health (if (> actual-damage current-health) u0 (- current-health actual-damage)))
    )
        (asserts! (is-eq tx-sender (var-get contract-owner)) err-owner-only)
        (map-set token-metadata token-id (merge metadata {
            health: new-health
        }))
        (ok new-health)
    )
)

(define-public (set-contract-owner (new-owner principal))
    (begin
        (asserts! (is-eq tx-sender (var-get contract-owner)) err-owner-only)
        (ok (var-set contract-owner new-owner))
    )
)