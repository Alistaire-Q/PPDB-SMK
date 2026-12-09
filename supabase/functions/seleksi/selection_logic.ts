export interface SelectionApplicant {
  id: string;
  nama_lengkap: string;
  jurusan_1_id: string;
  jurusan_2_id: string | null;
}

export interface SelectionDepartment {
  id: string;
  kode: string;
  kuota: number;
}

export interface ScoredApplicant {
  pendaftar: SelectionApplicant;
  skor: number;
  skorZonasi: number;
  skorPrestasi: number;
  skorAfirmasi: number;
  keterangan: string;
}

export interface SelectionResult {
  pendaftar_id: string;
  skor_akhir: number;
  skor_zonasi: number;
  skor_prestasi: number;
  skor_afirmasi: number;
  peringkat: number | null;
  status_diterima: "diterima" | "tidakDiterima" | "cadangan";
  jurusan_diterima_id: string | null;
  keterangan: string;
}

export function canRunSelectionAction(role: string, action: string): boolean {
  if (action === "approve") return role === "kepalaSekolah";
  return role === "admin" &&
    ["hitung", "publish", "reset"].includes(action);
}

export function approvalMatchesPeriod(
  isApproved: string | undefined,
  approvedPeriodId: string | undefined,
  activePeriodId: string,
): boolean {
  return isApproved === "true" && approvedPeriodId === activePeriodId;
}

export function allocateSelection(
  items: ScoredApplicant[],
  departments: SelectionDepartment[],
  reservePercent: number,
): {
  results: SelectionResult[];
  remainingSeats: Record<string, number>;
} {
  if (
    !Number.isFinite(reservePercent) ||
    reservePercent < 0 ||
    reservePercent > 100
  ) {
    throw new RangeError("Persentase kuota cadangan harus antara 0 dan 100.");
  }

  const remainingSeats = new Map(
    departments.map((department) => [
      department.id,
      Math.max(department.kuota, 0),
    ]),
  );
  const reserveSlots = new Map(
    departments.map((department) => [
      department.id,
      Math.ceil(Math.max(department.kuota, 0) * reservePercent / 100),
    ]),
  );
  const reserveUsed = new Map<string, number>();
  const ranks = new Map<string, number>();
  const results: SelectionResult[] = [];

  for (const item of items) {
    const applicant = item.pendaftar;
    const preferences = [
      applicant.jurusan_1_id,
      applicant.jurusan_2_id,
    ].filter((id): id is string => id !== null);
    const admittedDepartment = preferences.find(
      (id) => (remainingSeats.get(id) ?? 0) > 0,
    );

    if (admittedDepartment) {
      remainingSeats.set(
        admittedDepartment,
        (remainingSeats.get(admittedDepartment) ?? 0) - 1,
      );
      const rank = (ranks.get(admittedDepartment) ?? 0) + 1;
      ranks.set(admittedDepartment, rank);
      results.push(toResult(item, {
        status: "diterima",
        departmentId: admittedDepartment,
        rank,
        note: `Diterima di pilihan ${
          admittedDepartment === applicant.jurusan_1_id ? "1" : "2"
        }. `,
      }));
      continue;
    }

    const reserveDepartment = preferences.find(
      (id) => (reserveUsed.get(id) ?? 0) < (reserveSlots.get(id) ?? 0),
    );
    if (reserveDepartment) {
      reserveUsed.set(
        reserveDepartment,
        (reserveUsed.get(reserveDepartment) ?? 0) + 1,
      );
      const rank = (ranks.get(reserveDepartment) ?? 0) + 1;
      ranks.set(reserveDepartment, rank);
      results.push(toResult(item, {
        status: "cadangan",
        departmentId: reserveDepartment,
        rank,
        note: `Masuk kuota cadangan pilihan ${
          reserveDepartment === applicant.jurusan_1_id ? "1" : "2"
        }. `,
      }));
      continue;
    }

    results.push(toResult(item, {
      status: "tidakDiterima",
      departmentId: null,
      rank: null,
      note: "Kuota pilihan dan cadangan penuh. ",
    }));
  }

  return {
    results,
    remainingSeats: Object.fromEntries(remainingSeats),
  };
}

function toResult(
  item: ScoredApplicant,
  allocation: {
    status: SelectionResult["status_diterima"];
    departmentId: string | null;
    rank: number | null;
    note: string;
  },
): SelectionResult {
  return {
    pendaftar_id: item.pendaftar.id,
    skor_akhir: item.skor,
    skor_zonasi: item.skorZonasi,
    skor_prestasi: item.skorPrestasi,
    skor_afirmasi: item.skorAfirmasi,
    peringkat: allocation.rank,
    status_diterima: allocation.status,
    jurusan_diterima_id: allocation.departmentId,
    keterangan: `${allocation.note}${item.keterangan}`,
  };
}
