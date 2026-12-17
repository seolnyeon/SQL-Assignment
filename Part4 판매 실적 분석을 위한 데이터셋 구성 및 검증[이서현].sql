/*
===============================================================================
SQL & 데이터베이스 통합 개인과제

Part 4. 판매 실적 분석을 위한 데이터셋 구성 및 검증
===============================================================================

[과제 개요 및 실무 시나리오]
판매 거래와 제품·제품군·거래처·영업부서 정보를 결합하고 분석용 View를 구성합니다.

[과제 목표]
복수 테이블 JOIN, View 생성 및 데이터 정합성 검증

[사용 환경]
- PostgreSQL, DBeaver

[데이터베이스 준비 안내]
Part 0 SQL을 실행하여 관계형 테이블을 준비하세요.
분석 기간: 2025-04-01 이상, 2025-07-01 미만
반품을 제외한 모든 판매 거래를 분석합니다. 결제 상태는 제한하지 않습니다.
할인 등이 반영된 sale_amount를 사용하며 기존 테이블을 수정하거나 삭제하지 않습니다.

[사용 데이터]
- 원본 파일: 제약회사_제품판매_데이터.csv
- 테이블: sales, products, product_groups, customers, sales_departments

[제출 결과물]
- 문제별 SQL 코드, 실행 결과 또는 화면 캡처
- 검증 결과 및 판단 근거, 필수 설명(주석)
- 기존 Part 1~3과 동일한 GitHub 저장소에 제출

[실행 전 확인]
===============================================================================
*/

/* ============================================================================
문제 4-1. 판매 실적 분석을 위한 데이터셋 구성 및 검증
===============================================================================
[필수 요구사항]
1. sales를 기준으로 products, product_groups, customers, sales_departments를 결합하세요. PK와 FK를 확인하여 JOIN 조건을 작성하세요.
2. 공통 기간 및 반품 제외 조건을 적용하세요.
3. 다음 14개 컬럼을 출력하세요.
   sale_id, sale_date, product_id, product_name, product_group_name,
   sales_dept_id, sales_dept_name, customer_name, customer_type,
   customer_region, sales_type, quantity, sale_amount, payment_status
4. 조회 쿼리를 base_sales라는 View로 생성하세요.
5. View 조회 결과를 sale_date 오름차순, sale_id 오름차순으로 정렬하세요.
6. 아래 검증 항목을 SQL로 확인하세요.

[참고 SQL]
INNER JOIN, LEFT JOIN, WHERE, CREATE VIEW, COUNT(*), COUNT(DISTINCT ...), IS NULL, SUM()
===============================================================================
*/

-- 4-1. View 생성 SQL 작성
DROP VIEW IF EXISTS base_sales;   -- 다시 실행해도 오류가 나지 않도록 기존 View를 먼저 지움    
CREATE VIEW base_sales AS
SELECT s.sale_id,
       s.sale_date,
       s.product_id,
       p.product_name,
       pg.product_group_name,
       s.sales_dept_id,
       d.sales_dept_name,
       c.customer_name,
       c.customer_type,
       c.customer_region,
       s.sales_type,
       s.quantity,
       s.sale_amount,
       s.payment_status
FROM   sales s
JOIN   products          p  ON s.product_id       = p.product_id
JOIN   product_groups    pg ON p.product_group_id = pg.product_group_id
JOIN   customers         c  ON s.customer_id      = c.customer_id
JOIN   sales_departments d  ON s.sales_dept_id    = d.sales_dept_id
WHERE  s.sale_date >= '2025-04-01'
  AND  s.sale_date <  '2025-07-01'
  AND  s.sales_type <> '반품';

-- View 조회 및 정렬 SQL 작성

SELECT *
FROM base_sales
ORDER BY sale_date ASC,
		 sale_id   ASC;

-- 검증 1. 결합 전 거래 건수 (동일 기간 및 반품 제외 조건)

SELECT COUNT(*) AS before_join_count
FROM   sales
WHERE  sale_date >= '2025-04-01'
  AND  sale_date <  '2025-07-01'
  AND  sales_type <> '반품';

-- 검증 2. 결합 후 거래 건수

SELECT COUNT(*) AS after_join_count
FROM   base_sales;

-- 검증 3. 전체 행 수와 고유 sale_id 개수 비교

SELECT COUNT(*)                AS total_rows,
       COUNT(DISTINCT sale_id) AS unique_sale_ids
FROM   base_sales;

-- 검증 4. 제품명, 제품군명, 거래처명, 영업부서명, 판매금액의 NULL 건수

SELECT SUM(CASE WHEN product_name       IS NULL THEN 1 ELSE 0 END) AS null_product_name,
       SUM(CASE WHEN product_group_name IS NULL THEN 1 ELSE 0 END) AS null_product_group_name,
       SUM(CASE WHEN customer_name      IS NULL THEN 1 ELSE 0 END) AS null_customer_name,
       SUM(CASE WHEN sales_dept_name    IS NULL THEN 1 ELSE 0 END) AS null_sales_dept_name,
       SUM(CASE WHEN sale_amount        IS NULL THEN 1 ELSE 0 END) AS null_sale_amount
FROM   base_sales;

-- 검증 5. 동일 조건의 결합 전후 판매금액 합계 비교

SELECT (SELECT SUM(sale_amount)
        FROM   sales
        WHERE  sale_date >= '2025-04-01'
          AND  sale_date <  '2025-07-01'
          AND  sales_type <> '반품')          AS before_join_sum,
       (SELECT SUM(sale_amount) FROM base_sales) AS after_join_sum;

/* ============================================================================
[필수 설명 및 결과 해석]
1. 각 JOIN 키를 선택한 이유를 PK/FK 관계 중심으로 설명하세요.
답변: 
sales.product_id(FK) → products.product_id(PK), sales.customer_id(FK) → customers.customer_id(PK), sales.sales_dept_id(FK) → sales_departments.sales_dept_id(PK)로 연결했다. 
sales에는 제품군 ID가 없으므로 products.product_group_id(FK) → product_groups.product_group_id(PK)로 products를 거쳐 제품군을 연결했다. 
부모 테이블의 키가 PK(중복 없음)이므로 판매 한 건에 정확히 한 행씩만 매칭되어, 결합 후에도 한 행이 한 거래를 의미한다.

2. INNER JOIN 또는 LEFT JOIN 선택 이유와 분석 목적에 대한 적합성을 설명하세요.
답변: 
INNER JOIN을 사용했다. 
Part 0에서 sales의 product_id·customer_id·sales_dept_id가 NOT NULL이고 FK 제약으로 부모 테이블에 반드시 존재하므로, INNER JOIN으로도 누락되는 거래가 없다(검증 1·2: 140건 = 140건). 
분석 목적상 제품·제품군·거래처·부서 정보가 모두 있는 거래만 의미가 있으므로 INNER JOIN이 적합하다. 
마스터 정보 누락 여부를 점검하는 것이 목적이라면, 짝이 없는 거래를 NULL로 남겨 보여주는 LEFT JOIN이 유리하다.

3. 반품 제외 이유와 반품 포함 시 판매금액의 의미를 설명하세요.
답변: 
이번 분석은 '얼마나 팔았는가(판매 실적)'를 보는 것이 목적이다. 반품은 수량과 금액이 음수로 기록되어, 포함하면 거래 건수는 늘고(140→143건) 합계와 평균은 줄어든다(합계 164,379,915원 → 163,218,215원). 
반품을 포함하면 판매에서 반품을 차감한 '순매출'을 분석하게 되어, 판매 활동의 규모와는 다른 의미가 된다.

4. 실제 검증 수치를 근거로 거래 누락 및 중복 여부를 판단하세요.
답변: 
결합 전 거래 140건과 결합 후 140건이 같아 누락이 없다. 전체 행 140행과 고유 sale_id 140개가 같아 중복도 없다. 
제품명·제품군명·거래처명·영업부서명·판매금액의 NULL은 모두 0건이고, 판매금액 합계도 결합 전후 모두 164,379,915원으로 일치한다. 
따라서 데이터셋 구성은 적절하다.

===============================================================================
*/

/*
[제출 전 확인]
[ ] 5개 테이블을 정확한 키로 결합했다.
[ ] 제품과 제품군의 연결 관계를 확인했다.
[ ] 기간 및 반품 제외 조건과 14개 컬럼을 충족했다.
[ ] base_sales를 생성하고 지정된 순서로 조회했다.
[ ] 거래 단위, 중복, NULL, 판매금액 합계를 검증했다.
[ ] 실제 수치와 JOIN 및 필터링 선택 근거를 설명했다.
[ ] 실행 결과 또는 화면 캡처와 SQL 파일을 GitHub에 제출했다.
*/
