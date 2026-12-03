/-
  juvenile-sense: Formal Verification of Closed Fractal 504 FSM
  Architecture: 504 = 3 × 168 + 168 (Plan B) | Basis: LCM(24, 21) = 168
  Style: Euler-Kernel-Lean4 (zero external dependencies, pure Lean 4 kernel)
-/

namespace Juvenile504

/-- Архитектурные константы пространства -/
def SPACE_504 : Nat := 504
def SUBSYS_168 : Nat := 168
def CYCLE_24 : Nat := 24
def CYCLE_21 : Nat := 21

/-- Битовые флаги статусов и ошибок (соответствуют src/fractal_504.asm) -/
def STATUS_PLAN_B       : UInt32 := 0x01
def ERR_NULL_PTR        : UInt32 := 0x02
def ERR_INVARIANT_24_21 : UInt32 := 0x04

/-- Теорема 1: Фундаментальная декомпозиция 504 = 3 × 168 и базис LCM(24, 21) = 168 -/
theorem space_504_decomposition :
    SPACE_504 = 3 * SUBSYS_168 ∧ Nat.lcm CYCLE_24 CYCLE_21 = SUBSYS_168 := by
  decide

/-- Состояние фрактального узла (модель 64-байтной структуры FractalNode) -/
structure FractalNode where
  globalIdx    : Nat
  subsysId     : Nat
  local168     : Nat
  mod24        : Nat
  mod21        : Nat
  entropyArrow : Bool   -- false = forward (+1), true = backward (-1)
  entropyDelta : Nat
  planBActive  : Bool
  errorMask    : UInt32
  deriving Repr, DecidableEq

/-- Аппаратная проверка инварианта 24 / 21 по Китайской теореме об остатках (КТО) -/
def verifyInvariant24_21 (n : FractalNode) : Bool :=
  n.mod24 < CYCLE_24 &&
  n.mod21 < CYCLE_21 &&
  n.local168 % CYCLE_24 == n.mod24 &&
  n.local168 % CYCLE_21 == n.mod21

/-- Доказательство точности магического деления на 3 и 7 (0xAAAB и 0x924A) -/
theorem magic_div3_exact :
    ∀ u : Fin 45, ((u.val * 0xAAAB) >>> 17) = u.val / 3 := by
  decide

theorem magic_div7_exact :
    ∀ v : Fin 21, ((v.val * 0x924A) >>> 18) = v.val / 7 := by
  decide

/-- Отражающий шаг внутри замкнутого контура [0 .. bound - 1] без ветвлений -/
def reflectiveStep (idx : Nat) (arrow : Bool) (bound : Nat) : Nat × Bool :=
  if !arrow then
    -- Движение вперед (+1): удар о верхний барьер (bound - 1) отражает в (bound - 2)
    if idx + 1 >= bound then
      (bound - 2, true)
    else
      (idx + 1, false)
  else
    -- Движение назад (-1): удар о нижний барьер (0) отражает в 1
    if idx == 0 then
      (1, false)
    else
      (idx - 1, true)

/-- Теорема 2: Замкнутость отражающих барьеров (индекс никогда не покидает [0 .. N-1]) -/
theorem reflective_step_within_bounds (idx bound : Nat) (arrow : Bool)
    (h_bound : bound ≥ 3) (h_idx : idx < bound) :
    (reflectiveStep idx arrow bound).1 < bound := by
  unfold reflectiveStep
  cases arrow <;> simp only [Bool.not_false, Bool.not_true, ↓reduceIte]
  · split <;> omega
  · split <;> omega

/-- Теорема 3: Удар о барьер 503 отражает координату в 502 и инвертирует стрелу энтропии -/
theorem barrier_503_inverts_entropy :
    reflectiveStep 503 false SPACE_504 = (502, true) := by
  decide

/-- Теорема 4: Удар о барьер 0 отражает координату в 1 и восстанавливает прямой ход -/
theorem barrier_0_inverts_entropy :
    reflectiveStep 0 true SPACE_504 = (1, false) := by
  decide

/-- Полный шаг фрактального узла с переходом в Plan B (168) при нарушении инварианта -/
def stepFractalNode (n : FractalNode) : FractalNode :=
  let crtOk := verifyInvariant24_21 n
  let stepErr : UInt32 := if crtOk then 0 else ERR_INVARIANT_24_21
  let accErr := n.errorMask ||| stepErr
  let triggerPlanB := n.planBActive || ((accErr &&& (~~~STATUS_PLAN_B)) != 0)
  let bound := if triggerPlanB then SUBSYS_168 else SPACE_504
  let baseIdx := if triggerPlanB then n.local168 else n.globalIdx
  let (nextIdx, nextArrow) := reflectiveStep baseIdx n.entropyArrow bound
  let nextLocal := nextIdx % SUBSYS_168
  let nextSubsys := if triggerPlanB then 3 else nextIdx / SUBSYS_168
  let finalMask := if triggerPlanB then (accErr ||| STATUS_PLAN_B) else accErr
  {
    globalIdx    := nextIdx,
    subsysId     := nextSubsys,
    local168     := nextLocal,
    mod24        := nextLocal % CYCLE_24,
    mod21        := nextLocal % CYCLE_21,
    entropyArrow := nextArrow,
    entropyDelta := n.entropyDelta + 1,
    planBActive  := triggerPlanB,
    errorMask    := finalMask
  }

/-- Теорема 5: Изоляция Plan B — при сбое инварианта 24/21 узел уходит в 4-ю подсистему (168) -/
theorem plan_b_fallback_on_crt_violation (n : FractalNode)
    (h_local_bound : n.local168 < SUBSYS_168)
    (h_violated : verifyInvariant24_21 n = false) :
    let n' := stepFractalNode n
    n'.planBActive = true ∧
    n'.subsysId = 3 ∧
    n'.globalIdx < SUBSYS_168 ∧
    (n'.errorMask &&& (STATUS_PLAN_B ||| ERR_INVARIANT_24_21)) = (STATUS_PLAN_B ||| ERR_INVARIANT_24_21) := by
  dsimp [stepFractalNode]
  rw [h_violated]
  simp only [Bool.false_eq_true, ↓reduceIte, Bool.or_true]
  refine ⟨rfl, rfl, ?_, ?_⟩
  · apply reflective_step_within_bounds
    · decide
    · exact h_local_bound
  · bv_decide

end Juvenile504
