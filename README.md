# Minesweeper AI Lab

Implementasi Kecerdasan Buatan untuk menyelesaikan permainan Minesweeper,
dibangun dengan Godot 4.7 dan GDScript. Proyek ini mengikuti `Proposal.pdf`
(Kelompok 2) sebagai acuan awal dan mengembangkannya menjadi empat agen aktif
(`Rule-Based Inference`, `CSP Paper`, `CSP Optimized`, dan
`CSP Optimized + Utility`), fitur analisis X-Ray, Solver Manager, dan metrik
komparasi.

## Menjalankan

Prasyarat: Godot 4.7 atau lebih baru (standard build, bukan .NET).

```bash
# dari folder proyek
godot --path .
```

Atau buka `project.godot` lewat Godot Project Manager, lalu tekan F5.

Build yang dipakai saat pengembangan: Godot `4.7.2.stable`.

## Kontrol

| Input                       | Aksi                               |
| --------------------------- | ---------------------------------- |
| Klik kiri                   | Buka sel                           |
| Klik kanan                  | Pasang / lepas bendera             |
| Klik kiri + kanan bersamaan | Chording                           |
| Klik tengah                 | Chording                           |
| `F`                         | Bendera pada sel yang sedang fokus |
| `X`                         | Aktifkan / matikan X-Ray           |
| `A`                         | Mulai / jeda autoplay              |
| `R`                         | Permainan baru                     |
| `Esc`                       | Hentikan autoplay                  |

Sel dapat difokuskan dengan `Tab`, lalu dibuka dengan `Enter` atau `Space`.

## Fitur permainan (proposal 3.1 dan 3.2)

- Papan dengan preset Beginner, Intermediate, Expert, dan ukuran custom.
- Seed dapat diisi agar susunan ranjau dapat direplikasi.
- Sel pertama selalu aman: ranjau dipasang setelah klik pertama.
- Angka 1-8, flood fill untuk sel kosong, bendera, dan chording.
- Timer, sisa ranjau, status menang / kalah, dan pembongkaran seluruh ranjau
  saat kalah.
- X-Ray: pengamat melihat posisi ranjau, tetapi agen tidak. Agen hanya menerima
  `agent_snapshot()` yang tidak memuat array ranjau.
- Solver Manager: agen dimuat dari folder `scripts/agents/` tanpa kompilasi
  ulang. Tambah file, tekan **Rescan**.
- Solver Control: setiap agen mendeklarasikan opsinya lewat
  `get_options_schema()`, dan UI membuat kontrolnya otomatis.
- Benchmark: membandingkan semua agen pada ukuran papan dan seed yang sama.

## Empat agen

1. **Rule-Based Inference** (`scripts/agents/rule_based_agent.gd`)
   Single Point Strategy: `MINES = NUMBER - ADJACENT_FLAGS`. Jika nilainya 0,
   sel di sekitar aman. Jika nilainya sama dengan jumlah sel tertutup, semuanya
   ranjau. Jika buntu, agen menebak sel berisiko lokal terkecil.

2. **CSP Paper** (`scripts/agents/paper_csp_agent.gd`)
   Replikasi pendekatan *Constraint Satisfaction Problem* dari Gardea, Koontz,
   & Silva (2015): pemodelan variabel frontier berdomain `{0, 1}`, penyederhanaan
   melalui *equation strategy* dan aturan *subset*, pemecahan komponen terhubung
   (*Union-Find*), serta pencarian *backtracking* berbatas 400.000 node.

3. **CSP Optimized** (`scripts/agents/optimized_csp_agent.gd`)
   Pengembangan optimasi CSP dengan penghitungan solusi kombinatorik per jumlah
   ranjau, *unit propagation* berulang, pemecahan subkomponen dinamis dan
   konvolusi, pemilihan variabel derajat keterhubungan aktif tertinggi,
   *memoization* (hingga 50.000 entri), anggaran pencarian bersama 400.000 node,
   serta pembobotan kombinatorial sisa ranjau global di luar frontier.

4. **CSP Optimized + Utility** (`scripts/agents/optimized_csp_utility_agent.gd`)
   Memperluas `CSP Optimized` dengan mekanisme *Expected Information Utility*
   pada fase tebakan: mengevaluasi seluruh kandidat dalam batas toleransi risiko
   `utility_margin` (default `0.02` / 2%) dan memilih kandidat dengan peluang sel
   bernilai nol (*cascade* / *flood fill*) dan jumlah tetangga tertutup tertinggi.

*(Implementasi awal `csp_agent.gd` dan `csp_utility_agent.gd` diarsipkan di
`scripts/agents-unused/`).*

## Penanda di source code

GDScript memakai `#` untuk komentar, bukan `//`. Setiap konsep diberi tag yang
sama di seluruh proyek (implementasi prototipe awal berada di
`scripts/agents-unused/`):

| Tag                                                 | Arti                                             | Lokasi utama                                                                 |
| --------------------------------------------------- | ------------------------------------------------ | ---------------------------------------------------------------------------- |
| `[GOAL-BASED AGENT]`                                | Tujuan menang dan loop evaluasi aksi             | `minesweeper_board.gd` (`reveal`), `main.gd` (`_on_autoplay_tick`)           |
| `[UTILITY-BASED AGENT]`                             | Pemilihan langkah berdasarkan utilitas informasi | `optimized_csp_agent.gd`, `optimized_csp_utility_agent.gd`                   |
| `[OPTIMIZED CSP + UTILITY AGENT]`                   | Tebakan utilitas dalam margin risiko             | `optimized_csp_utility_agent.gd` (`_best_guess`, `_utility_better`)          |
| `[RULE-BASED INFERENCE]`                            | Inferensi aturan lokal                           | `rule_based_agent.gd`                                                        |
| `[SINGLE POINT STRATEGY]`                           | Rumus `MINES = NUMBER - ADJACENT_FLAGS`          | `rule_based_agent.gd`                                                        |
| `[CSP]` / `[CSP: VARIABLES]` / `[CSP: CONSTRAINTS]` | Model CSP                                        | `paper_csp_agent.gd`, `optimized_csp_agent.gd` (`next_move`)                 |
| `[CONSTRAINT PROPAGATION]`                          | Reduksi domain                                   | `paper_csp_agent.gd` (`_simplify`), `optimized_csp_agent.gd` (`_propagate`)  |
| `[BACKTRACKING]`                                    | Pencarian solusi & enumerasi komponen            | `paper_csp_agent.gd` (`_solve_component`), `optimized_csp_agent.gd` (`_solve_sub`) |
| `[DETERMINISTIC SOLUTION SEARCH]`                   | Enumerasi & deduksi deterministik                | `paper_csp_agent.gd`, `optimized_csp_agent.gd` (`_certain_move`)             |
| `[SOLVER MANAGER]`                                  | Pemuatan agen modular                            | `solver_manager.gd`, `main.gd` (`_discover_agents`)                          |
| `[SOLVER CONTROL]`                                  | Konfigurasi agen dari UI                         | `solver_agent.gd`, `main.gd` (`_build_agent_options`)                        |
| `[X-RAY]`                                           | Tampilan ranjau untuk pengamat                   | `main.gd` (`_on_xray_toggled`, `_update_cell`)                               |
| `[METRICS]`                                         | Rasio menang, tebakan, durasi, biaya node        | `benchmark_runner.gd`, `main.gd` (`_render_benchmark`)                       |
| `[GAME RULES]`                                      | Aturan permainan                                 | `minesweeper_board.gd`                                                       |
| `[BOARD GENERATION]`                                | Pembangkitan papan ber-seed                      | `minesweeper_board.gd` (`generate`)                                          |

Peta lengkap per sub-bab proposal ada di `CODE_MAP.md`.

## Menambah agen baru

1. Buat file di `scripts/agents/`, misalnya `random_agent.gd`.
2. Turunkan dari `SolverAgent` dan implementasikan `next_move()`.

```gdscript
class_name RandomAgent
extends SolverAgent

func _init() -> void:
    display_name = "Random"
    description = "Contoh agen baru"

func next_move(state: Dictionary) -> AgentMove:
    var values: PackedInt32Array = state["values"]
    for i in values.size():
        if values[i] < 0:
            return AgentMove.reveal(i, "Pilih sel tertutup pertama", true, 0.5)
    return AgentMove.none()
```

3. Tekan **Rescan** di panel Solver. Agen langsung muncul tanpa kompilasi ulang.

Agen yang butuh parameter dapat mengoverride `get_options_schema()` dan
`configure()`. Contohnya ada di `optimized_csp_agent.gd` dan
`optimized_csp_utility_agent.gd`.

## Pengujian

```bash
# logika papan + tiga agen (100 game per agen)
godot --headless --path . --script res://tests/run_headless.gd

# smoke test UI: scene, klik, X-Ray, autoplay, benchmark, preset Expert
godot --headless --path . --script res://tests/run_ui_test.gd

# laporan benchmark lengkap
godot --headless --path . --script res://tests/bench_report.gd
```

Hasil yang diharapkan dari `run_headless.gd`: semua tes lulus, dan tidak ada
langkah "pasti" dari CSP yang justru mengenai ranjau.

## Contoh hasil benchmark

Diukur lewat tombol Benchmark pada UI Godot 4.7, `seed 1..N`, batas 400.000
node, dan `utility_margin = 0.02`, dengan keempat agen menjalankan konfigurasi
papan dan langkah awal yang sama:

| Papan                         | Game | Rule-Based | CSP Paper | CSP Optimized | CSP Optimized + Utility |
| ----------------------------- | ---: | ---------: | --------: | ------------: | ----------------------: |
| Beginner 9x9, 10 ranjau       |  100 |        85% |       93% |           94% |                     94% |
| Intermediate 16x16, 40 ranjau |  100 |        58% |       85% |           88% |                     88% |
| Expert 30x16, 99 ranjau       |   50 |         2% |       44% |           54% |                     56% |

Angka di atas berasal dari satu kali run yang dapat direplikasi (`seed 1..N`).
`CSP Optimized` dan `CSP Optimized + Utility` secara konsisten menekan biaya
simpul pencarian per langkah dibandingkan `CSP Paper` (misalnya dari `15.0`
menjadi `4.8` node/langkah pada uji Expert 50 game di atas) sekaligus
meningkatkan rasio kemenangan serta akurasi tebakan.

## Struktur folder

```
project.godot
scenes/main.tscn
scripts/
  core/minesweeper_board.gd               aturan permainan + snapshot agen
  core/benchmark_runner.gd                metrik komparasi
  agents/solver_agent.gd                  kontrak agen
  agents/agent_move.gd                    representasi aksi
  agents/rule_based_agent.gd              agen 1 (Rule-Based Inference)
  agents/paper_csp_agent.gd               agen 2 (CSP Paper)
  agents/optimized_csp_agent.gd           agen 3 (CSP Optimized)
  agents/optimized_csp_utility_agent.gd   agen 4 (CSP Optimized + Utility)
  agents/solver_manager.gd                pemuatan agen modular
  agents-unused/                          implementasi awal yang diarsipkan
    csp_agent.gd
    csp_utility_agent.gd
  ui/cell_button.gd                       kontrol per sel
  ui/main.gd                              UI, timer, X-Ray, benchmark
tests/
  run_headless.gd
  run_ui_test.gd
  bench_report.gd
```
