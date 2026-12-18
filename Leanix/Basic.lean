module

public import Mathlib.Tactic

@[expose] public section

/-!
# Smoke test for the editor setup

* VS Code: put the cursor inside a proof; the Lean infoview shows the goal.
* Helix (`lean-dev Leanix/Basic.lean`): put the cursor on a tactic and press
  `space k` (or `C-g`); lean-tui on the right shows goals and the proof graph.
* Unicode input: in insert mode type `\to`, `\N`, `\forall`, `\a` and accept
  the completion.
-/

namespace Leanix

theorem add_comm' (a b : ℕ) : a + b = b + a := by
  induction a with
  | zero => simp
  | succ n ih => omega

theorem sq_nonneg' (x : ℝ) : 0 ≤ x ^ 2 := by
  positivity

def double (n : ℕ) : ℕ := n + n

theorem double_eq (n : ℕ) : double n = 2 * n := by
  unfold double
  ring

end Leanix
