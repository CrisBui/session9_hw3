CREATE TABLE Products(
    product_id SERIAL PRIMARY KEY,
    category_id INT,
    price NUMERIC(10, 2),
    stock_quantity INT
);

INSERT INTO Products (category_id, price, stock_quantity)
SELECT
    floor(random() * 50 + 1)::INT AS category_id,              -- 50 danh mục sản phẩm khác nhau
    ROUND((random() * 4990 + 10)::NUMERIC, 2) AS price,         -- Giá từ 10.00 đến 5000.00
    floor(random() * 500)::INT AS stock_quantity
FROM generate_series(1, 20000) AS gs;


-- 1
CREATE INDEX idx_product_category_id ON Products(category_id);
CLUSTER Products USING idx_product_category_id;

-- 2
CREATE INDEX idx_product_price ON Products(price);

-- 3
EXPLAIN ANALYSE
SELECT * FROM Products
WHERE category_id = '45'
ORDER BY price;

/*
1. Vai trò của Clustered Index (category_id) đối với mệnh đề WHERE
Cơ chế quét điểm cực nhanh: Do chúng ta đã chạy lệnh CLUSTER, toàn bộ các dòng dữ liệu của cùng một danh mục (ví dụ category_id = 5) sẽ nằm xếp chồng liên tiếp cạnh nhau trên cùng một vùng bộ nhớ của ổ đĩa (Data Pages).
Tối ưu hóa I/O bộ nhớ đệm: Hệ thống chỉ cần định vị khối (Page) đầu tiên chứa danh mục số 5, sau đó đọc liên tiếp (Sequential Read) các dòng bên cạnh. Việc này giúp giảm thiểu tối đa số lần đầu đọc ghi của ổ đĩa phải nhảy cóc qua lại (Random I/O), tăng tốc tốc độ nạp dữ liệu lên RAM gấp nhiều lần.
2. Vai trò của Non-clustered Index (price) đối với mệnh đề ORDER BY
Loại bỏ hoàn toàn bước Sort dữ liệu: Thông thường, để sắp xếp kết quả theo giá tăng dần, Database sẽ phải bốc toàn bộ dữ liệu thỏa mãn lên vùng nhớ tạm Work_Mem và chạy thuật toán QuickSort (gây tốn CPU).
Do cột price đã có sẵn chỉ mục idx_products_price_non_clustered, các con trỏ dữ liệu trong cây Index đã được sắp đặt theo thứ tự từ thấp đến cao. Trình tối ưu hóa của Postgres (Planner) sẽ nhìn vào chỉ mục này để trích xuất thẳng các dòng dữ liệu ra theo đúng thứ tự có sẵn mà không cần thực hiện hành động Sort thực tế nào nữa (Trong kết quả EXPLAIN bạn sẽ không thấy dòng chữ Sort Method: quicksort).
*/
