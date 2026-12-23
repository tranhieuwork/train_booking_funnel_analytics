# Train Booking Funnel Analysis

> Dự án cá nhân: phân tích hành trình tìm kiếm và đặt vé tàu trực tuyến bằng PostgreSQL và Power BI.

## Bài toán

Người dùng rời đi ở bước nào trong hành trình đặt vé, và nên ưu tiên cải thiện điều gì?

- Hành vi duyệt: xem chuyến → chọn chuyến → chọn ghế → điền thông tin → thanh toán
- Kết cục đơn hàng và khoảng trống trong tracking thanh toán
- Tìm kiếm không có kết quả theo tuyến và số ngày đặt trước
- Giá, tỷ lệ lấp đầy ghế, mã giảm giá

## Tôi đã làm gì

- Kiểm tra chất lượng dữ liệu event (thiếu `device_id`, thiếu event, ngày đi trong quá khứ)
- Dựng lại session bằng window function (ngắt khi nghỉ hơn 30 phút)
- Mô hình hoá thành `fact_sessions`, `fact_orders`, `fact_trip_selections`, `dim_date`
- Viết truy vấn đối chiếu số liệu trước khi nạp vào Power BI
- Dựng dashboard 3 trang và viết báo cáo đề xuất hành động kèm KPI

## Công cụ

PostgreSQL · SQL (CTE, window function, JSONB) · Power BI · DAX

## Cấu trúc

```
sql/      00_setup → 08_validation, run_all.sql
docs/     mô hình dữ liệu, DAX measures
report/   báo cáo phân tích
```

## Dữ liệu

Dữ liệu event **không công khai và không kèm trong repo**. Muốn chạy lại cần một file CSV đúng schema trong `sql/00_setup.sql`.

## Cách chạy

1. Tạo database: `createdb train_booking`
2. Chạy `psql -d train_booking -f sql/00_setup.sql`
3. Nạp CSV vào `public.train_events_raw` bằng lệnh `\copy` ghi trong file trên
4. Chạy `psql -d train_booking -f sql/run_all.sql`

Các con số "kỳ vọng" trong file SQL chỉ đúng với bộ dữ liệu gốc.

## Giới hạn

- Dữ liệu 55 ngày, chỉ trên web, không có nguồn traffic và chi phí
- Trạng thái giao dịch chỉ ghi nhận `successful`, nên không kết luận được thanh toán thất bại
- Các mối liên hệ về giá, ghế, mã giảm giá chỉ là tương quan

## Tác giả

Trần Trung Hiếu
