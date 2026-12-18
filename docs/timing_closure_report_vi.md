# Báo cáo sửa timing ORCA_TOP

Oct 23, 2026 · @Beacrox

ORCA_TOP đã đạt timing ở lab8. Setup là 0 / 0 / 0 trên cả 3 scenario setup, hold bằng 0. Xuất phát từ WNS -0.22 ns sau CTS, qua route_opt rồi 5 đợt ECO, diện tích chỉ tăng 25 µm².

## Tổng quan thiết kế

ORCA_TOP gồm khoảng 52 nghìn cell chuẩn và 40 macro SRAM. Thiết kế có 2 vùng điện áp và 7 clock, được kiểm tra trên 4 scenario.

| Thông số | Giá trị |
|---|---|
| Công nghệ, tool | SAED32nm 1P9M, Synopsys ICC2 O-2018.06-SP1 |
| Kích thước die | 1013.08 × 780.82 µm (467 hàng cell) |
| Số cell | 52,010 cell, trong đó 5,427 tuần tự và 6,320 buffer/inverter; 40 macro SRAM |
| Diện tích cell | 440,051 µm², macro chiếm khoảng 60% |
| Mật độ placement | Khoảng 66% (đo ở lab8) |
| Khối chính | RISC_CORE, CONTEXT_MEM, PARSER, BLENDER_0/1, SDRAM_TOP, PCI_TOP, CLOCKING, bộ điều khiển OCC |
| Vùng điện áp | DEFAULT_VA và PD_RISC_CORE, có level shifter ở ranh giới hai vùng |
| Clock (chu kỳ) | SYS_2x_CLK 2.30 ns; SYS_CLK 4.60 ns; SDRAM_CLK và SD_DDR_CLK 4.10 ns; PCI_CLK 7.50 ns; ate_clk 30 ns (chế độ test) |
| Scenario setup | ss_Cmax_125c_func, ss_Cmax_m40c_func, ss_Cmax_125c_test |
| Scenario hold | ff_Cmin_125c_func |
| Ràng buộc | Uncertainty 0.10 ns (setup) và 0.05 ns (hold); derate 0.95 (setup) và 1.05 (hold) |

Theo yêu cầu của thầy, file power plan của lab bị lỗi nên chỉ cần đạt timing. Các lỗi PG và LVS do power plan gây ra không phải sửa.

## Các bản thiết kế đã lưu

Bản cuối là eco8_final. Bản này đã được lưu lại thành ORCA_TOP để lab9 mở; ORCA_TOP cũ được giữ lại dưới tên ORCA_TOP_old. Timing ghi trong bảng là số đo sau khi mở lại block.

| Giai đoạn | Bản (block) | Setup: WNS / TNS / số path âm | Hold | Thay đổi chính |
|---|---|---|---|---|
| Lab5 – CTS | cts | -0.22 / -1.23 / 28 |  | Xây cây clock, sửa đường enable của ICG SDRAM |
| Lab6 – sau CTS | final_opto | cần bổ sung |  | Tối ưu có bật CCD, thêm buffer ở chân SRAM |
| Lab7 – route | done_route_auto | khoảng -0.43 (cần đối chiếu) |  | Route xong, bật phân tích crosstalk |
| Lab8 – route_opt | done_route_opt | WNS -0.12 | 4 path âm | route_opt lần 1 |
| Lab8 – sửa hold | ORCA_TOP_old | -0.08 / -0.81 / 48 | 0 | Sửa tay các path hold |
| Lab8 – route_opt lần 2 | route_opt_2nd | -0.08 / -0.35 / 16 | -0.0004 / 2 path | route_opt có CCD và giảm crosstalk |
| Lab8 – ECO đợt 1 | eco4_vt | -0.08 / -0.24 / 7 | 0 | Đổi Vt 7 cell |
| Lab8 – ECO đợt 2 | eco5_buf | -0.002 / -0.004 / 3 | 0 | Buffer chân SRAM, useful skew 2 flop |
| Lab8 – ECO đợt 3 | eco6_final | -0.0001 / 1 path | 0 | Đổi Vt 2 cell, thêm 1 buffer chân SRAM |
| Lab8 – ECO đợt 4 | eco7_final | -0.0017 / 1 path | 0 | Useful skew ở ICG |
| Lab8 – ECO đợt 5 | eco8_final = ORCA_TOP | 0 / 0 / 0 | 0 | Đổi Vt 1 cell |

Cột block của lab5–lab7 là tên checkpoint trong thư viện; cần đối chiếu lại với report của từng lab.

## Từ placement đến route_opt

Ở mỗi giai đoạn, em kiểm tra trước rồi mới sửa, và chỉ sửa tay những gì tool không tự xử lý được.

- Placement (lab4). Sau place_opt, em kiểm tra congestion map, cell density, utilization và timing summary theo các bước kiểm tra chất lượng placement.

- Thiết lập MMMC gồm 4 corner và 4 scenario; derate 0.95 cho setup, 1.05 cho hold.

- Giữ min routing layer là M1 theo yêu cầu của thầy.

- Mật độ cell khoảng 66% (số đo ở lab8), còn chỗ cho buffer và đi dây.

- CTS (lab5). Sau khi dựng cây clock, setup còn -0.22 / -1.23 / 28.

- Path xấu nhất là đường tín hiệu enable vào ICG của khối SDRAM. Check clock gating ở đây chỉ có nửa chu kỳ.

- Em tăng size 1 cell logic (OA21) và 1 buffer trên đường này để tín hiệu tới sớm hơn.

- Sau CTS (lab6). Chạy tối ưu có bật CCD. Khi đó tool tối ưu đồng thời clock và data: ngoài data path, nó còn tự dịch latency clock của từng flop (useful skew).

- Thêm 2 buffer mạnh ở chân ra SRAM của CONTEXT_MEM, vì SRAM lái yếu mà phải kéo dây dài.

- Thêm 1 buffer HVT để sửa 1 path hold.

- Route (lab7). Timing xấu đi rõ sau route_auto.

- Sau khi route, tool tính RC thật của dây và bật phân tích crosstalk (SI), nên delay do nhiễu được cộng thêm.

- Corner 125°C xấu hơn vì điện trở dây tăng theo nhiệt độ.

- Route_opt (lab8). route_opt lần 1 còn WNS -0.12 và 4 path hold.

- Em sửa tay các path hold, chủ yếu là đường từ SRAM register file vào thanh ghi Oprnd_B của RISC_CORE. Cách sửa là làm chậm data path, sau khi đã kiểm tra setup còn dư. Kết quả: hold về 0, setup còn -0.08 / -0.81 / 48.

- Em thử đổi LVT hàng loạt để sửa setup, nhưng hold bị vỡ lại. Lý do: có khoảng 100 path hold chỉ dư dưới 0.01 ns. Em bỏ cách này.

- Chạy route_opt lần 2, bật CCD và giảm crosstalk, được -0.08 / -0.35 / 16. Phần còn lại tool không tự sửa được nữa, nên em chuyển sang ECO tay.

Câu hỏi còn mở: cần lấy từ report lab4 các số overflow congestion, utilization và WNS/TNS sau place_opt để điền vào đây.

## Năm đợt ECO ở lab8

Nguyên tắc chung: trước mỗi thay đổi, em kiểm tra margin ở phía bên kia (sửa setup thì xem hold, sửa hold thì xem setup) và kiểm tra cell, net có bị khóa không. Sau mỗi đợt, em route lại phần thay đổi, lưu thành block mới rồi mở lại để đo.

| Đợt | Phương pháp | Cell / khối được sửa | Lý do | Kết quả setup |
|---|---|---|---|---|
| 1 | Đổi Vt, giữ nguyên footprint (HVT→RVT, RVT→LVT) | 1 cổng XOR3 trong BLENDER_0; 1 flop bộ đếm trong OCC; 5 cổng AO22/OA21 trong chuỗi dịch SDRAM | Cell Vt cao mất 0.7–1.5 ns ở corner chậm; flop HVT có setup 1.2 ns. Đổi Vt không làm đổi dây; hold qua các cell này còn dư 0.13–0.39 ns | 16 → 7 path |
| 2 | Thêm buffer sát chân ra SRAM; useful skew ở chân clock của flop nhận | 4 chân ra SRAM của CONTEXT_MEM; 2 flop thanh ghi lệnh Crnt_Instrn_2 của RISC_CORE | SRAM lái yếu phải kéo dây 30–45 fF, transition 0.8–1.2 ns. Một số path chỉ gồm buffer LVT nên không giảm data path được nữa; cho clock flop nhận trễ thêm 0.04–0.06 ns, sau khi kiểm tra path đi ra và hold còn dư ≥ 0.12 ns | 7 → 3 path (WNS -0.002) |
| 3 | Đổi Vt; thêm 1 buffer ở chân SRAM | 1 MUX trong BLENDER_1; 1 cổng AND4 trong RISC_CORE; 1 chân SRAM cùng dãy với đợt 2 | Ba path sát 0. Chọn cell chỉ kéo 1 cell phía sau để không ảnh hưởng path khác | 3 → 1 path (-0.0001) |
| 4 | Useful skew ở chân clock của ICG | ICG của chuỗi dịch SDRAM (1345 flop phía sau) | Check clock gating nửa chu kỳ, cell đã toàn LVT, tăng size thì chậm hơn. Các path đi ra/vào nhóm 1345 flop dư hơn 1 ns | path ICG hết lỗi; 1 path trong nhóm bị lật âm (-0.0017) |
| 5 | Đổi Vt (HVT→RVT) | 1 cổng AO22 trong chuỗi dịch SDRAM | Sửa path vừa bị lật. Chỉ đổi Vt để không làm đổi dây | 0 / 0 / 0 |

Có một lần thử không dùng được: tăng size 2 cell nhỏ trên đường enable của ICG lại làm path chậm hơn (từ -0.01 xuống -0.04). Lý do là hai cell này chỉ kéo tải 1–2 fF, cell to hơn có điện dung bên trong lớn hơn. Em đã trả hai cell về như cũ.

## Kết quả cuối và những gì còn lại

Bản cuối đạt timing trên mọi scenario, không còn net hở, chỉ thêm 8 cell buffer so với sau route_opt.

| Chỉ số | route_opt_2nd | Bản cuối (ORCA_TOP) |
|---|---|---|
| Setup WNS / TNS / số path âm | -0.08 / -0.35 / 16 | 0 / 0 / 0 |
| Hold | -0.0004 / 2 path | 0 |
| Diện tích cell | 440,025.57 µm² | 440,050.73 µm² (+0.006%) |
| Net hở / lỗi antenna |  | 0 / 0 |
| Lỗi DRC route (check_routes) |  | 63 |
| Net vi phạm DRV (max cap, max tran) | 156 | 152 |

Những gì còn lại:

- Margin rất sát. Khoảng 19 path setup và 20 path hold chỉ dư từ +0.0004 đến +0.002 ns.

- DRV và DRC route chưa sửa. Bài chỉ yêu cầu timing, mà sửa thêm có thể làm lật timing đang sát 0. Một phần DRV nằm ở chân ra SRAM, nơi transition lên tới 0.8–1.2 ns.

- Lab9 báo lỗi khi chèn filler (CHF-075) ở góc die, chưa sửa xong. Em nghi do lưới nguồn, vì power plan của lab bị lỗi.

- Metal fill ở lab9 làm tăng điện dung giữa các dây, nhưng ICC2 mặc định không tính fill khi trích xuất RC. Vì vậy timing báo cáo lấy ở lab8.
