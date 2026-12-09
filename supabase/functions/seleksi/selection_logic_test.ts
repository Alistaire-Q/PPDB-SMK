import {
  allocateSelection,
  approvalMatchesPeriod,
  canRunSelectionAction,
  type ScoredApplicant,
} from "./selection_logic.ts";

function applicant(
  id: string,
  firstChoice: string,
  secondChoice: string | null = null,
): ScoredApplicant {
  return {
    pendaftar: {
      id,
      nama_lengkap: id,
      jurusan_1_id: firstChoice,
      jurusan_2_id: secondChoice,
    },
    skor: 90,
    skorZonasi: 0,
    skorPrestasi: 0,
    skorAfirmasi: 0,
    keterangan: "Test",
  };
}

Deno.test("cadangan uses ceil per department and rejects overflow", () => {
  const { results } = allocateSelection(
    [
      applicant("accepted", "a"),
      applicant("reserve", "a"),
      applicant("overflow", "a"),
    ],
    [{ id: "a", kode: "A", kuota: 1 }],
    10,
  );

  if (
    results.map((result) => result.status_diterima).join(",") !==
      "diterima,cadangan,tidakDiterima"
  ) {
    throw new Error(
      "Expected one seat, one rounded-up reserve slot, and overflow.",
    );
  }
});

Deno.test("cadangan can use a second-choice department's remaining reserve", () => {
  const { results } = allocateSelection(
    [
      applicant("accepted-a", "a"),
      applicant("accepted-b", "b"),
      applicant("reserve-a", "a"),
      applicant("reserve-b", "a", "b"),
    ],
    [
      { id: "a", kode: "A", kuota: 1 },
      { id: "b", kode: "B", kuota: 1 },
    ],
    100,
  );

  if (
    results[3].status_diterima !== "cadangan" ||
    results[3].jurusan_diterima_id !== "b"
  ) {
    throw new Error("Expected the applicant to use the second-choice reserve.");
  }
});

Deno.test("only the principal approves and only admin runs other actions", () => {
  if (
    !canRunSelectionAction("kepalaSekolah", "approve") ||
    canRunSelectionAction("admin", "approve") ||
    !canRunSelectionAction("admin", "hitung") ||
    canRunSelectionAction("kepalaSekolah", "publish") ||
    canRunSelectionAction("operator", "reset")
  ) {
    throw new Error("Selection action permissions do not match the policy.");
  }
});

Deno.test("approval cannot carry over to another active period", () => {
  if (
    !approvalMatchesPeriod("true", "period-a", "period-a") ||
    approvalMatchesPeriod("true", "period-a", "period-b") ||
    approvalMatchesPeriod("false", "period-a", "period-a")
  ) {
    throw new Error("Approval must belong to the currently active period.");
  }
});

Deno.test("invalid reserve percentages are rejected", () => {
  let rejected = false;
  try {
    allocateSelection([], [{ id: "a", kode: "A", kuota: 10 }], 101);
  } catch (error) {
    rejected = error instanceof RangeError;
  }
  if (!rejected) {
    throw new Error("Expected an out-of-range percentage to fail.");
  }
});
