;; title: EduPolicyDAO
;; version: 1.0.0
;; summary: Educational policy voting contract enabling transparent decision-making
;; description: This contract enables faculty and administration to participate in
;; transparent decision-making on institutional standards through a DAO structure
;; with oracle integration for external data verification.

;; constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-authorized (err u101))
(define-constant err-invalid-proposal (err u102))
(define-constant err-proposal-not-active (err u103))
(define-constant err-already-voted (err u104))
(define-constant err-proposal-expired (err u105))
(define-constant err-quorum-not-met (err u106))
(define-constant err-oracle-not-authorized (err u107))
(define-constant err-invalid-role (err u108))
(define-constant err-member-exists (err u109))

;; Voting parameters
(define-constant min-voting-period u144) ;; ~1 day in blocks (10 min blocks)
(define-constant max-voting-period u4320) ;; ~30 days in blocks

;; Member roles
(define-constant role-faculty u1)
(define-constant role-administration u2)
(define-constant role-both u3)

;; Proposal states
(define-constant state-active u1)
(define-constant state-passed u2)
(define-constant state-rejected u3)
(define-constant state-executed u4)

;; data vars
(define-data-var proposal-count uint u0)
(define-data-var quorum-percentage uint u30) ;; 30% quorum required
(define-data-var approval-threshold uint u51) ;; 51% approval required
(define-data-var total-members uint u0)

;; data maps

;; Track DAO members with their roles
(define-map members
    principal
    {
        role: uint,
        active: bool,
        joined-at: uint
    }
)

;; Track proposals
(define-map proposals
    uint
    {
        proposer: principal,
        title: (string-ascii 100),
        description: (string-utf8 500),
        policy-category: (string-ascii 50),
        start-block: uint,
        end-block: uint,
        votes-for: uint,
        votes-against: uint,
        state: uint,
        executed: bool,
        oracle-verified: bool,
        oracle-data: (optional (string-utf8 200))
    }
)

;; Track individual votes
(define-map votes
    {proposal-id: uint, voter: principal}
    {
        vote: bool, ;; true = for, false = against
        voting-power: uint,
        block-height: uint
    }
)

;; Authorized oracles for external data verification
(define-map oracles
    principal
    {
        authorized: bool,
        name: (string-ascii 50),
        added-at: uint
    }
)

;; Track oracle submissions for proposals
(define-map oracle-submissions
    {proposal-id: uint, oracle: principal}
    {
        data: (string-utf8 200),
        verified: bool,
        submitted-at: uint
    }
)

;; Member management functions

;; Add a new member to the DAO
(define-public (add-member (member principal) (member-role uint))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (asserts! (or (is-eq member-role role-faculty)
                     (is-eq member-role role-administration)
                     (is-eq member-role role-both)) err-invalid-role)
        (asserts! (is-none (map-get? members member)) err-member-exists)

        (map-set members member {
            role: member-role,
            active: true,
            joined-at: stacks-block-height
        })

        (var-set total-members (+ (var-get total-members) u1))
        (ok true)
    )
)

;; Update member status
(define-public (update-member-status (member principal) (active bool))
    (let
        (
            (member-data (unwrap! (map-get? members member) err-not-authorized))
        )
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)

        (map-set members member (merge member-data {active: active}))

        (if active
            (var-set total-members (+ (var-get total-members) u1))
            (var-set total-members (- (var-get total-members) u1))
        )
        (ok true)
    )
)

;; Oracle management

;; Add an authorized oracle
(define-public (add-oracle (oracle principal) (oracle-name (string-ascii 50)))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)

        (map-set oracles oracle {
            authorized: true,
            name: oracle-name,
            added-at: stacks-block-height
        })
        (ok true)
    )
)

;; Remove oracle authorization
(define-public (revoke-oracle (oracle principal))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)

        (map-set oracles oracle {
            authorized: false,
            name: "",
            added-at: stacks-block-height
        })
        (ok true)
    )
)

;; Proposal management

;; Create a new policy proposal
(define-public (create-proposal
    (title (string-ascii 100))
    (description (string-utf8 500))
    (policy-category (string-ascii 50))
    (voting-period uint))
    (let
        (
            (proposal-id (+ (var-get proposal-count) u1))
            (member-data (unwrap! (map-get? members tx-sender) err-not-authorized))
            (end-block (+ stacks-block-height voting-period))
        )
        ;; Validate member is active
        (asserts! (get active member-data) err-not-authorized)

        ;; Validate voting period
        (asserts! (>= voting-period min-voting-period) err-invalid-proposal)
        (asserts! (<= voting-period max-voting-period) err-invalid-proposal)

        ;; Create proposal
        (map-set proposals proposal-id {
            proposer: tx-sender,
            title: title,
            description: description,
            policy-category: policy-category,
            start-block: stacks-block-height,
            end-block: end-block,
            votes-for: u0,
            votes-against: u0,
            state: state-active,
            executed: false,
            oracle-verified: false,
            oracle-data: none
        })

        (var-set proposal-count proposal-id)
        (ok proposal-id)
    )
)

;; Cast a vote on a proposal
(define-public (vote (proposal-id uint) (vote-for bool))
    (let
        (
            (proposal (unwrap! (map-get? proposals proposal-id) err-invalid-proposal))
            (member-data (unwrap! (map-get? members tx-sender) err-not-authorized))
            (voting-power (get-voting-power (get role member-data)))
        )
        ;; Validate member is active
        (asserts! (get active member-data) err-not-authorized)

        ;; Validate proposal is active
        (asserts! (is-eq (get state proposal) state-active) err-proposal-not-active)

        ;; Validate voting period
        (asserts! (< stacks-block-height (get end-block proposal)) err-proposal-expired)

        ;; Validate member hasn't voted
        (asserts! (is-none (map-get? votes {proposal-id: proposal-id, voter: tx-sender}))
                 err-already-voted)

        ;; Record vote
        (map-set votes {proposal-id: proposal-id, voter: tx-sender} {
            vote: vote-for,
            voting-power: voting-power,
            block-height: stacks-block-height
        })

        ;; Update proposal vote counts
        (if vote-for
            (map-set proposals proposal-id
                (merge proposal {votes-for: (+ (get votes-for proposal) voting-power)}))
            (map-set proposals proposal-id
                (merge proposal {votes-against: (+ (get votes-against proposal) voting-power)}))
        )

        (ok true)
    )
)

;; Oracle submits verification data for a proposal
(define-public (submit-oracle-data
    (proposal-id uint)
    (data (string-utf8 200))
    (verified bool))
    (let
        (
            (proposal (unwrap! (map-get? proposals proposal-id) err-invalid-proposal))
            (oracle-data (unwrap! (map-get? oracles tx-sender) err-oracle-not-authorized))
        )
        ;; Validate oracle is authorized
        (asserts! (get authorized oracle-data) err-oracle-not-authorized)

        ;; Record oracle submission
        (map-set oracle-submissions {proposal-id: proposal-id, oracle: tx-sender} {
            data: data,
            verified: verified,
            submitted-at: stacks-block-height
        })

        ;; Update proposal with oracle data
        (map-set proposals proposal-id (merge proposal {
            oracle-verified: verified,
            oracle-data: (some data)
        }))

        (ok true)
    )
)

;; Finalize a proposal after voting period ends
(define-public (finalize-proposal (proposal-id uint))
    (let
        (
            (proposal (unwrap! (map-get? proposals proposal-id) err-invalid-proposal))
            (total-votes (+ (get votes-for proposal) (get votes-against proposal)))
            (total-possible-votes (var-get total-members))
            (vote-percentage (if (> total-possible-votes u0)
                               (/ (* total-votes u100) total-possible-votes)
                               u0))
            (approval-percentage (if (> total-votes u0)
                                   (/ (* (get votes-for proposal) u100) total-votes)
                                   u0))
        )
        ;; Validate proposal is still active
        (asserts! (is-eq (get state proposal) state-active) err-proposal-not-active)

        ;; Validate voting period has ended
        (asserts! (>= stacks-block-height (get end-block proposal)) err-proposal-not-active)

        ;; Check quorum
        (asserts! (>= vote-percentage (var-get quorum-percentage)) err-quorum-not-met)

        ;; Determine outcome
        (if (>= approval-percentage (var-get approval-threshold))
            (begin
                (map-set proposals proposal-id (merge proposal {state: state-passed}))
                (ok {status: "passed", votes-for: (get votes-for proposal), votes-against: (get votes-against proposal)}))
            (begin
                (map-set proposals proposal-id (merge proposal {state: state-rejected}))
                (ok {status: "rejected", votes-for: (get votes-for proposal), votes-against: (get votes-against proposal)}))
        )
    )
)

;; Execute a passed proposal (placeholder for actual execution logic)
(define-public (execute-proposal (proposal-id uint))
    (let
        (
            (proposal (unwrap! (map-get? proposals proposal-id) err-invalid-proposal))
        )
        ;; Only contract owner can execute
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)

        ;; Validate proposal passed
        (asserts! (is-eq (get state proposal) state-passed) err-proposal-not-active)

        ;; Validate not already executed
        (asserts! (not (get executed proposal)) err-proposal-not-active)

        ;; Mark as executed
        (map-set proposals proposal-id (merge proposal {
            executed: true,
            state: state-executed
        }))

        (ok true)
    )
)

;; Governance parameter updates

;; Update quorum percentage
(define-public (update-quorum (new-quorum uint))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (asserts! (<= new-quorum u100) err-invalid-proposal)
        (var-set quorum-percentage new-quorum)
        (ok true)
    )
)

;; Update approval threshold
(define-public (update-threshold (new-threshold uint))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (asserts! (<= new-threshold u100) err-invalid-proposal)
        (var-set approval-threshold new-threshold)
        (ok true)
    )
)

;; read only functions

;; Get member information
(define-read-only (get-member (member principal))
    (map-get? members member)
)

;; Get proposal details
(define-read-only (get-proposal (proposal-id uint))
    (map-get? proposals proposal-id)
)

;; Get vote details
(define-read-only (get-vote (proposal-id uint) (voter principal))
    (map-get? votes {proposal-id: proposal-id, voter: voter})
)

;; Get oracle information
(define-read-only (get-oracle (oracle principal))
    (map-get? oracles oracle)
)

;; Get oracle submission for a proposal
(define-read-only (get-oracle-submission (proposal-id uint) (oracle principal))
    (map-get? oracle-submissions {proposal-id: proposal-id, oracle: oracle})
)

;; Get current governance parameters
(define-read-only (get-governance-params)
    {
        quorum-percentage: (var-get quorum-percentage),
        approval-threshold: (var-get approval-threshold),
        total-members: (var-get total-members),
        proposal-count: (var-get proposal-count)
    }
)

;; Check if proposal has reached quorum
(define-read-only (check-quorum (proposal-id uint))
    (match (map-get? proposals proposal-id)
        proposal
        (let
            (
                (total-votes (+ (get votes-for proposal) (get votes-against proposal)))
                (total-possible-votes (var-get total-members))
                (vote-percentage (if (> total-possible-votes u0)
                                   (/ (* total-votes u100) total-possible-votes)
                                   u0))
            )
            (ok (>= vote-percentage (var-get quorum-percentage)))
        )
        err-invalid-proposal
    )
)

;; Get proposal status and results
(define-read-only (get-proposal-status (proposal-id uint))
    (match (map-get? proposals proposal-id)
        proposal
        (let
            (
                (total-votes (+ (get votes-for proposal) (get votes-against proposal)))
                (approval-percentage (if (> total-votes u0)
                                       (/ (* (get votes-for proposal) u100) total-votes)
                                       u0))
            )
            (ok {
                state: (get state proposal),
                votes-for: (get votes-for proposal),
                votes-against: (get votes-against proposal),
                total-votes: total-votes,
                approval-percentage: approval-percentage,
                is-active: (and (is-eq (get state proposal) state-active)
                               (< stacks-block-height (get end-block proposal))),
                oracle-verified: (get oracle-verified proposal)
            })
        )
        err-invalid-proposal
    )
)

;; private functions

;; Calculate voting power based on role
(define-private (get-voting-power (role uint))
    (if (is-eq role role-both)
        u2  ;; Members with both roles get double voting power
        u1  ;; Faculty or Administration get 1 vote
    )
)
