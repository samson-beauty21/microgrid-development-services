;; Microgrid Development Services Contract
;; Energy system platform for feasibility studies and implementation management

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-unauthorized (err u102))
(define-constant err-invalid-phase (err u103))

;; Data Variables
(define-data-var project-counter uint u0)
(define-data-var milestone-counter uint u0)

;; Data Maps
(define-map microgrid-projects
    { project-id: uint }
    {
        client: principal,
        developer: principal,
        location: (string-ascii 100),
        capacity-kw: uint,
        current-phase: (string-ascii 30),
        total-budget: uint,
        spent: uint,
        created-at: uint
    }
)

(define-map feasibility-studies
    { project-id: uint }
    {
        load-analysis: uint,
        renewable-potential: uint,
        storage-requirement: uint,
        grid-integration: bool,
        financial-viability: uint,
        completed: bool
    }
)

(define-map system-designs
    { project-id: uint }
    {
        solar-capacity: uint,
        battery-capacity: uint,
        generator-backup: uint,
        control-system: (string-ascii 50),
        design-approved: bool
    }
)

(define-map financing-plans
    { project-id: uint }
    {
        total-cost: uint,
        equity-amount: uint,
        debt-amount: uint,
        incentives: uint,
        financing-secured: bool
    }
)

(define-map implementation-milestones
    { milestone-id: uint }
    {
        project-id: uint,
        milestone-name: (string-ascii 100),
        target-date: uint,
        completion-date: uint,
        completed: bool,
        payment-amount: uint
    }
)

;; Project Management Functions
(define-public (create-project
    (client principal)
    (location (string-ascii 100))
    (capacity uint)
    (budget uint))
    (let
        (
            (project-id (+ (var-get project-counter) u1))
        )
        (map-set microgrid-projects
            { project-id: project-id }
            {
                client: client,
                developer: tx-sender,
                location: location,
                capacity-kw: capacity,
                current-phase: "feasibility",
                total-budget: budget,
                spent: u0,
                created-at: stacks-block-height
            }
        )
        (var-set project-counter project-id)
        (ok project-id)
    )
)

;; Feasibility Study Functions
(define-public (complete-feasibility
    (project-id uint)
    (load uint)
    (renewable uint)
    (storage uint)
    (grid-ready bool)
    (viability-score uint))
    (let
        (
            (project (unwrap! (map-get? microgrid-projects { project-id: project-id }) err-not-found))
        )
        (asserts! (is-eq tx-sender (get developer project)) err-unauthorized)
        (asserts! (is-eq (get current-phase project) "feasibility") err-invalid-phase)
        (map-set feasibility-studies
            { project-id: project-id }
            {
                load-analysis: load,
                renewable-potential: renewable,
                storage-requirement: storage,
                grid-integration: grid-ready,
                financial-viability: viability-score,
                completed: true
            }
        )
        (map-set microgrid-projects
            { project-id: project-id }
            (merge project { current-phase: "design" })
        )
        (ok true)
    )
)

;; System Design Functions
(define-public (submit-system-design
    (project-id uint)
    (solar uint)
    (battery uint)
    (generator uint)
    (controls (string-ascii 50)))
    (let
        (
            (project (unwrap! (map-get? microgrid-projects { project-id: project-id }) err-not-found))
        )
        (asserts! (is-eq tx-sender (get developer project)) err-unauthorized)
        (asserts! (is-eq (get current-phase project) "design") err-invalid-phase)
        (map-set system-designs
            { project-id: project-id }
            {
                solar-capacity: solar,
                battery-capacity: battery,
                generator-backup: generator,
                control-system: controls,
                design-approved: false
            }
        )
        (ok true)
    )
)

(define-public (approve-design (project-id uint))
    (let
        (
            (project (unwrap! (map-get? microgrid-projects { project-id: project-id }) err-not-found))
            (design (unwrap! (map-get? system-designs { project-id: project-id }) err-not-found))
        )
        (asserts! (is-eq tx-sender (get client project)) err-unauthorized)
        (map-set system-designs
            { project-id: project-id }
            (merge design { design-approved: true })
        )
        (map-set microgrid-projects
            { project-id: project-id }
            (merge project { current-phase: "financing" })
        )
        (ok true)
    )
)

;; Financing Functions
(define-public (setup-financing
    (project-id uint)
    (total uint)
    (equity uint)
    (debt uint)
    (incentives uint))
    (let
        (
            (project (unwrap! (map-get? microgrid-projects { project-id: project-id }) err-not-found))
        )
        (asserts! (is-eq tx-sender (get developer project)) err-unauthorized)
        (asserts! (is-eq (get current-phase project) "financing") err-invalid-phase)
        (map-set financing-plans
            { project-id: project-id }
            {
                total-cost: total,
                equity-amount: equity,
                debt-amount: debt,
                incentives: incentives,
                financing-secured: false
            }
        )
        (ok true)
    )
)

(define-public (secure-financing (project-id uint))
    (let
        (
            (project (unwrap! (map-get? microgrid-projects { project-id: project-id }) err-not-found))
            (financing (unwrap! (map-get? financing-plans { project-id: project-id }) err-not-found))
        )
        (asserts! (or
            (is-eq tx-sender (get developer project))
            (is-eq tx-sender (get client project))) err-unauthorized)
        (map-set financing-plans
            { project-id: project-id }
            (merge financing { financing-secured: true })
        )
        (map-set microgrid-projects
            { project-id: project-id }
            (merge project { current-phase: "implementation" })
        )
        (ok true)
    )
)

;; Implementation Management Functions
(define-public (add-milestone
    (project-id uint)
    (name (string-ascii 100))
    (target-date uint)
    (payment uint))
    (let
        (
            (project (unwrap! (map-get? microgrid-projects { project-id: project-id }) err-not-found))
            (milestone-id (+ (var-get milestone-counter) u1))
        )
        (asserts! (is-eq tx-sender (get developer project)) err-unauthorized)
        (map-set implementation-milestones
            { milestone-id: milestone-id }
            {
                project-id: project-id,
                milestone-name: name,
                target-date: target-date,
                completion-date: u0,
                completed: false,
                payment-amount: payment
            }
        )
        (var-set milestone-counter milestone-id)
        (ok milestone-id)
    )
)

(define-public (complete-milestone (milestone-id uint))
    (let
        (
            (milestone (unwrap! (map-get? implementation-milestones { milestone-id: milestone-id }) err-not-found))
            (project (unwrap! (map-get? microgrid-projects { project-id: (get project-id milestone) }) err-not-found))
            (new-spent (+ (get spent project) (get payment-amount milestone)))
        )
        (asserts! (or
            (is-eq tx-sender (get developer project))
            (is-eq tx-sender (get client project))) err-unauthorized)
        (map-set implementation-milestones
            { milestone-id: milestone-id }
            (merge milestone { 
                completed: true,
                completion-date: stacks-block-height
            })
        )
        (map-set microgrid-projects
            { project-id: (get project-id milestone) }
            (merge project { spent: new-spent })
        )
        (ok true)
    )
)

;; Read-only Functions
(define-read-only (get-project (project-id uint))
    (ok (map-get? microgrid-projects { project-id: project-id }))
)

(define-read-only (get-feasibility (project-id uint))
    (ok (map-get? feasibility-studies { project-id: project-id }))
)

(define-read-only (get-design (project-id uint))
    (ok (map-get? system-designs { project-id: project-id }))
)

(define-read-only (get-financing (project-id uint))
    (ok (map-get? financing-plans { project-id: project-id }))
)

(define-read-only (get-milestone (milestone-id uint))
    (ok (map-get? implementation-milestones { milestone-id: milestone-id }))
)

(define-read-only (get-project-count)
    (ok (var-get project-counter))
)

