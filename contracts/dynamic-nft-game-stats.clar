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

(define-map equipment-items uint {
    name: (string-ascii 50),
    item-type: (string-ascii 20),
    attack-bonus: uint,
    defense-bonus: uint,
    health-bonus: uint,
    level-requirement: uint,
    is-active: bool
})

(define-map character-equipment uint {
    weapon: (optional uint),
    armor: (optional uint),
    accessory: (optional uint)
})

(define-data-var last-equipment-id uint u0)

(define-map marketplace-listings uint {
    seller: principal,
    price: uint,
    is-active: bool,
    listed-at: uint
})

(define-data-var marketplace-fee-rate uint u250)
(define-data-var total-marketplace-fees uint u0)

(define-map staked-characters uint {
    staker: principal,
    staked-at: uint,
    last-claim: uint,
    is-staked: bool
})

(define-data-var base-reward-rate uint u10)
(define-data-var total-staking-pool uint u0)

(define-map achievement-definitions uint {
    name: (string-ascii 50),
    description: (string-ascii 200),
    requirement-type: (string-ascii 20),
    requirement-value: uint,
    is-active: bool
})

(define-map player-achievements {player: principal, achievement-id: uint} {
    earned-at: uint,
    character-id: (optional uint)
})

(define-map player-achievement-count principal uint)

(define-data-var last-achievement-id uint u0)

(define-constant err-owner-only (err u100))
(define-constant err-not-token-owner (err u101))
(define-constant err-token-not-found (err u102))
(define-constant err-invalid-stats (err u103))
(define-constant err-insufficient-experience (err u104))
(define-constant err-max-level-reached (err u105))
(define-constant err-equipment-not-found (err u106))
(define-constant err-level-requirement-not-met (err u107))
(define-constant err-invalid-equipment-type (err u108))
(define-constant err-listing-not-found (err u109))
(define-constant err-insufficient-payment (err u110))
(define-constant err-cannot-buy-own-character (err u111))
(define-constant err-listing-inactive (err u112))
(define-constant err-character-not-staked (err u113))
(define-constant err-character-already-staked (err u114))
(define-constant err-no-rewards-available (err u115))
(define-constant err-achievement-not-found (err u116))
(define-constant err-achievement-already-earned (err u117))
(define-constant err-achievement-requirement-not-met (err u118))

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
        metadata (let (
            (equipment (default-to {weapon: none, armor: none, accessory: none} 
                        (map-get? character-equipment token-id)))
            (weapon-bonus (get-equipment-stat-bonus (get weapon equipment) "attack"))
            (armor-bonus (get-equipment-stat-bonus (get armor equipment) "defense"))
            (accessory-bonus (get-equipment-stat-bonus (get accessory equipment) "health"))
        )
            (ok (+ 
                (* (get level metadata) u10)
                (+ (get attack metadata) weapon-bonus)
                (+ (get defense metadata) armor-bonus)
                (/ (+ (get health metadata) accessory-bonus) u10)
            ))
        )
        (err err-token-not-found)
    )
)

(define-read-only (get-equipment-stat-bonus (equipment-id (optional uint)) (stat-type (string-ascii 20)))
    (match equipment-id
        id (match (map-get? equipment-items id)
            equipment (if (get is-active equipment)
                (if (is-eq stat-type "attack")
                    (get attack-bonus equipment)
                    (if (is-eq stat-type "defense")
                        (get defense-bonus equipment)
                        (if (is-eq stat-type "health")
                            (get health-bonus equipment)
                            u0)))
                u0)
            u0)
        u0
    )
)

(define-read-only (get-equipment-info (equipment-id uint))
    (ok (map-get? equipment-items equipment-id))
)

(define-read-only (get-character-equipment (token-id uint))
    (ok (map-get? character-equipment token-id))
)

(define-read-only (get-marketplace-listing (token-id uint))
    (ok (map-get? marketplace-listings token-id))
)

(define-read-only (get-marketplace-fee-rate)
    (ok (var-get marketplace-fee-rate))
)

(define-read-only (calculate-marketplace-fee (price uint))
    (ok (/ (* price (var-get marketplace-fee-rate)) u10000))
)

(define-read-only (get-staking-info (token-id uint))
    (ok (map-get? staked-characters token-id))
)

(define-read-only (calculate-staking-rewards (token-id uint))
    (match (map-get? staked-characters token-id)
        stake-info (if (get is-staked stake-info)
            (match (map-get? token-metadata token-id)
                metadata (let (
                    (blocks-staked (- stacks-block-height (get last-claim stake-info)))
                    (character-power (unwrap-panic (get-character-power token-id)))
                    (level-multiplier (get level metadata))
                    (base-rate (var-get base-reward-rate))
                    (reward (* blocks-staked (* base-rate (+ level-multiplier (/ character-power u100)))))
                )
                    (ok reward)
                )
                (err err-token-not-found))
            (ok u0))
        (ok u0)
    )
)

(define-read-only (get-total-staking-pool)
    (ok (var-get total-staking-pool))
)

(define-read-only (get-achievement-definition (achievement-id uint))
    (ok (map-get? achievement-definitions achievement-id))
)

(define-read-only (get-player-achievement (player principal) (achievement-id uint))
    (ok (map-get? player-achievements {player: player, achievement-id: achievement-id}))
)

(define-read-only (get-player-achievement-count (player principal))
    (ok (default-to u0 (map-get? player-achievement-count player)))
)

(define-read-only (check-achievement-eligibility (player principal) (achievement-id uint) (character-id uint))
    (match (map-get? achievement-definitions achievement-id)
        achievement (if (get is-active achievement)
            (match (map-get? token-metadata character-id)
                metadata (let (
                    (requirement-type (get requirement-type achievement))
                    (requirement-value (get requirement-value achievement))
                    (level (get level metadata))
                    (wins (get wins metadata))
                    (power (unwrap-panic (get-character-power character-id)))
                )
                    (ok (if (is-eq requirement-type "level")
                        (>= level requirement-value)
                        (if (is-eq requirement-type "wins")
                            (>= wins requirement-value)
                            (if (is-eq requirement-type "power")
                                (>= power requirement-value)
                                false))))
                )
                (err err-token-not-found))
            (ok false))
        (err err-achievement-not-found)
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

(define-public (create-equipment (name (string-ascii 50)) (item-type (string-ascii 20)) 
                              (attack-bonus uint) (defense-bonus uint) (health-bonus uint) 
                              (level-requirement uint))
    (let (
        (equipment-id (+ (var-get last-equipment-id) u1))
    )
        (asserts! (is-eq tx-sender (var-get contract-owner)) err-owner-only)
        (asserts! (or (is-eq item-type "weapon") 
                     (or (is-eq item-type "armor") 
                         (is-eq item-type "accessory"))) err-invalid-equipment-type)
        (map-set equipment-items equipment-id {
            name: name,
            item-type: item-type,
            attack-bonus: attack-bonus,
            defense-bonus: defense-bonus,
            health-bonus: health-bonus,
            level-requirement: level-requirement,
            is-active: true
        })
        (var-set last-equipment-id equipment-id)
        (ok equipment-id)
    )
)

(define-public (equip-item (token-id uint) (equipment-id uint))
    (let (
        (owner (unwrap! (nft-get-owner? game-character token-id) err-token-not-found))
        (metadata (unwrap! (map-get? token-metadata token-id) err-token-not-found))
        (equipment (unwrap! (map-get? equipment-items equipment-id) err-equipment-not-found))
        (current-equipment (default-to {weapon: none, armor: none, accessory: none} 
                           (map-get? character-equipment token-id)))
        (item-type (get item-type equipment))
        (level-requirement (get level-requirement equipment))
    )
        (asserts! (is-eq tx-sender owner) err-not-token-owner)
        (asserts! (>= (get level metadata) level-requirement) err-level-requirement-not-met)
        (asserts! (get is-active equipment) err-equipment-not-found)
        (begin
            (if (is-eq item-type "weapon")
                (map-set character-equipment token-id (merge current-equipment {weapon: (some equipment-id)}))
                (if (is-eq item-type "armor")
                    (map-set character-equipment token-id (merge current-equipment {armor: (some equipment-id)}))
                    (if (is-eq item-type "accessory")
                        (map-set character-equipment token-id (merge current-equipment {accessory: (some equipment-id)}))
                        false)))
            (ok true)
        )
    )
)

(define-public (unequip-item (token-id uint) (item-type (string-ascii 20)))
    (let (
        (owner (unwrap! (nft-get-owner? game-character token-id) err-token-not-found))
        (current-equipment (default-to {weapon: none, armor: none, accessory: none} 
                           (map-get? character-equipment token-id)))
    )
        (asserts! (is-eq tx-sender owner) err-not-token-owner)
        (asserts! (or (is-eq item-type "weapon") 
                     (or (is-eq item-type "armor") 
                         (is-eq item-type "accessory"))) err-invalid-equipment-type)
        (begin
            (if (is-eq item-type "weapon")
                (map-set character-equipment token-id (merge current-equipment {weapon: none}))
                (if (is-eq item-type "armor")
                    (map-set character-equipment token-id (merge current-equipment {armor: none}))
                    (if (is-eq item-type "accessory")
                        (map-set character-equipment token-id (merge current-equipment {accessory: none}))
                        false)))
            (ok true)
        )
    )
)

(define-public (list-character-for-sale (token-id uint) (price uint))
    (let (
        (owner (unwrap! (nft-get-owner? game-character token-id) err-token-not-found))
    )
        (asserts! (is-eq tx-sender owner) err-not-token-owner)
        (asserts! (> price u0) err-insufficient-payment)
        (map-set marketplace-listings token-id {
            seller: tx-sender,
            price: price,
            is-active: true,
            listed-at: stacks-block-height
        })
        (ok true)
    )
)

(define-public (cancel-listing (token-id uint))
    (let (
        (listing (unwrap! (map-get? marketplace-listings token-id) err-listing-not-found))
        (seller (get seller listing))
    )
        (asserts! (is-eq tx-sender seller) err-not-token-owner)
        (map-set marketplace-listings token-id (merge listing {is-active: false}))
        (ok true)
    )
)

(define-public (buy-character (token-id uint))
    (let (
        (listing (unwrap! (map-get? marketplace-listings token-id) err-listing-not-found))
        (seller (get seller listing))
        (price (get price listing))
        (is-active (get is-active listing))
        (fee (/ (* price (var-get marketplace-fee-rate)) u10000))
        (seller-payment (- price fee))
    )
        (asserts! is-active err-listing-inactive)
        (asserts! (not (is-eq tx-sender seller)) err-cannot-buy-own-character)
        (try! (stx-transfer? price tx-sender (as-contract tx-sender)))
        (try! (as-contract (stx-transfer? seller-payment tx-sender seller)))
        (var-set total-marketplace-fees (+ (var-get total-marketplace-fees) fee))
        (try! (nft-transfer? game-character token-id seller tx-sender))
        (map-set marketplace-listings token-id (merge listing {is-active: false}))
        (ok true)
    )
)

(define-public (withdraw-marketplace-fees)
    (let (
        (fees (var-get total-marketplace-fees))
    )
        (asserts! (is-eq tx-sender (var-get contract-owner)) err-owner-only)
        (asserts! (> fees u0) err-insufficient-payment)
        (try! (as-contract (stx-transfer? fees tx-sender (var-get contract-owner))))
        (var-set total-marketplace-fees u0)
        (ok fees)
    )
)

(define-public (set-marketplace-fee-rate (new-rate uint))
    (begin
        (asserts! (is-eq tx-sender (var-get contract-owner)) err-owner-only)
        (asserts! (<= new-rate u1000) err-invalid-stats)
        (ok (var-set marketplace-fee-rate new-rate))
    )
)

(define-public (stake-character (token-id uint))
    (let (
        (owner (unwrap! (nft-get-owner? game-character token-id) err-token-not-found))
        (existing-stake (map-get? staked-characters token-id))
    )
        (asserts! (is-eq tx-sender owner) err-not-token-owner)
        (asserts! (is-none existing-stake) err-character-already-staked)
        (map-set staked-characters token-id {
            staker: tx-sender,
            staked-at: stacks-block-height,
            last-claim: stacks-block-height,
            is-staked: true
        })
        (ok true)
    )
)

(define-public (unstake-character (token-id uint))
    (let (
        (stake-info (unwrap! (map-get? staked-characters token-id) err-character-not-staked))
        (staker (get staker stake-info))
    )
        (asserts! (is-eq tx-sender staker) err-not-token-owner)
        (asserts! (get is-staked stake-info) err-character-not-staked)
        (try! (claim-staking-rewards token-id))
        (map-set staked-characters token-id (merge stake-info {is-staked: false}))
        (ok true)
    )
)

(define-public (claim-staking-rewards (token-id uint))
    (let (
        (stake-info (unwrap! (map-get? staked-characters token-id) err-character-not-staked))
        (staker (get staker stake-info))
        (rewards (unwrap! (calculate-staking-rewards token-id) err-no-rewards-available))
    )
        (asserts! (is-eq tx-sender staker) err-not-token-owner)
        (asserts! (get is-staked stake-info) err-character-not-staked)
        (asserts! (> rewards u0) err-no-rewards-available)
        (asserts! (>= (var-get total-staking-pool) rewards) err-insufficient-payment)
        (try! (as-contract (stx-transfer? rewards tx-sender staker)))
        (var-set total-staking-pool (- (var-get total-staking-pool) rewards))
        (map-set staked-characters token-id (merge stake-info {last-claim: stacks-block-height}))
        (ok rewards)
    )
)

(define-public (fund-staking-pool (amount uint))
    (begin
        (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))
        (var-set total-staking-pool (+ (var-get total-staking-pool) amount))
        (ok amount)
    )
)

(define-public (set-base-reward-rate (new-rate uint))
    (begin
        (asserts! (is-eq tx-sender (var-get contract-owner)) err-owner-only)
        (ok (var-set base-reward-rate new-rate))
    )
)

(define-public (create-achievement (name (string-ascii 50)) (description (string-ascii 200))
                                (requirement-type (string-ascii 20)) (requirement-value uint))
    (let (
        (achievement-id (+ (var-get last-achievement-id) u1))
    )
        (asserts! (is-eq tx-sender (var-get contract-owner)) err-owner-only)
        (asserts! (or (is-eq requirement-type "level")
                     (or (is-eq requirement-type "wins")
                         (is-eq requirement-type "power"))) err-invalid-stats)
        (map-set achievement-definitions achievement-id {
            name: name,
            description: description,
            requirement-type: requirement-type,
            requirement-value: requirement-value,
            is-active: true
        })
        (var-set last-achievement-id achievement-id)
        (ok achievement-id)
    )
)

(define-public (claim-achievement (achievement-id uint) (character-id uint))
    (let (
        (achievement (unwrap! (map-get? achievement-definitions achievement-id) err-achievement-not-found))
        (owner (unwrap! (nft-get-owner? game-character character-id) err-token-not-found))
        (existing-achievement (map-get? player-achievements {player: tx-sender, achievement-id: achievement-id}))
        (is-eligible (unwrap! (check-achievement-eligibility tx-sender achievement-id character-id) err-achievement-requirement-not-met))
    )
        (asserts! (is-eq tx-sender owner) err-not-token-owner)
        (asserts! (get is-active achievement) err-achievement-not-found)
        (asserts! (is-none existing-achievement) err-achievement-already-earned)
        (asserts! is-eligible err-achievement-requirement-not-met)
        (map-set player-achievements {player: tx-sender, achievement-id: achievement-id} {
            earned-at: stacks-block-height,
            character-id: (some character-id)
        })
        (map-set player-achievement-count tx-sender 
            (+ (default-to u0 (map-get? player-achievement-count tx-sender)) u1))
        (ok true)
    )
)

(define-public (toggle-achievement-status (achievement-id uint) (active bool))
    (let (
        (achievement (unwrap! (map-get? achievement-definitions achievement-id) err-achievement-not-found))
    )
        (asserts! (is-eq tx-sender (var-get contract-owner)) err-owner-only)
        (map-set achievement-definitions achievement-id (merge achievement {is-active: active}))
        (ok true)
    )
)

(define-public (set-contract-owner (new-owner principal))
    (begin
        (asserts! (is-eq tx-sender (var-get contract-owner)) err-owner-only)
        (ok (var-set contract-owner new-owner))
    )
)

(define-map operator-approvals {owner: principal, operator: principal} bool)

(define-read-only (get-operator-approval (owner principal) (operator principal))
    (ok (default-to false (map-get? operator-approvals {owner: owner, operator: operator})))
)

(define-read-only (is-approved-or-owner (token-id uint) (spender principal))
    (match (nft-get-owner? game-character token-id)
        owner (ok (or (is-eq spender owner) (default-to false (map-get? operator-approvals {owner: owner, operator: spender}))))
        (err err-token-not-found)
    )
)

(define-public (set-operator-approval (operator principal) (approved bool))
    (begin
        (map-set operator-approvals {owner: tx-sender, operator: operator} approved)
        (ok approved)
    )
)

(define-public (safe-transfer (token-id uint) (recipient principal))
    (let (
        (owner (unwrap! (nft-get-owner? game-character token-id) err-token-not-found))
        (approved (or (is-eq tx-sender owner) (default-to false (map-get? operator-approvals {owner: owner, operator: tx-sender}))))
    )
        (asserts! approved err-not-token-owner)
        (try! (nft-transfer? game-character token-id owner recipient))
        (ok true)
    )
)
