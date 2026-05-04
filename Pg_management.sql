create database Pg_management  

use Pg_management

----TOTAL NUMBER OF PROPERTIES CITY WISE-----
select City,Count(*) as Total_Properties
from PG_dim_properties Group by City

select Property_id,count(*) as Total_rooms
FROM PG_dim_rooms group by Property_ID

select Status, Count(*) as count From PG_dim_tenants
GROUP BY Status

Select Property_ID,count(*) AS
Total_Bookings From PG_dim_rooms
Group by Property_ID

select sum(Amount_Paid) as Total_Revenue
From PG_fact_payments
where Payment_Status='Paid'

select top 5 Property_ID,sum(Amount_Paid) as Revenue
from PG_fact_payments
where Payment_Status='Paid'
Group by Property_ID

select 
	year(Payment_Date) AS year,
	month(Payment_Date) as month,
	sum(Amount_Paid) as monthly_revenue
From PG_fact_payments
where Payment_Status='Paid'
Group by 
	year(Payment_Date),
	month(Payment_Date)
order by year,month

select count(*) as total_bookings,Property_ID 
from PG_fact_bookings
group by Property_ID

/*occupancy rate*/
select Property_ID,count(distinct case when '2024-06-01'>=Check_In_Date AND '2024-06-01'<=Check_Out_Date
Then Room_id END)* 100.0
/ count(distinct Room_id) as 
occupancy_rate
from PG_fact_bookings 
group by property_id 

/*total expenses per property*/
select Property_ID,sum(Amount) as total_expenses
From PG_fact_expenses
group by Property_ID

/*profit per property*/
SELECT 
    r.property_id,
    r.revenue,
    ISNULL(e.expenses, 0) AS expenses,
    r.revenue - ISNULL(e.expenses, 0) AS profit
FROM 
(
    SELECT 
        b.property_id,
        SUM(p.Amount_Paid) AS revenue
    FROM PG_fact_payments p
    JOIN PG_fact_bookings b 
        ON p.booking_id = b.booking_id
    WHERE p.payment_status = 'Paid'
    GROUP BY b.property_id
) r
LEFT JOIN 
(
    SELECT 
        Property_ID,
        SUM(Amount) AS expenses
    FROM PG_fact_expenses
    GROUP BY property_id
) e
ON r.property_id = e.property_id;

/* rank properties based on revenue */
select b.Property_ID,sum(p.Amount_Paid) as revenue,
RANK() Over (Order by sum(p.Amount_Paid) desc) as
rank_position
from PG_fact_payments p
join PG_fact_bookings b
ON p.Booking_ID=b.Booking_ID
where p.Payment_Status='Paid'
group by b.Property_ID

/* tenant who paid highest total amount */
select top 1
Tenant_ID,sum(Amount_Paid) as total_paid
from PG_fact_payments
where Payment_Status='Paid'
group by Tenant_ID
order by total_paid desc

/* most common complaint type */
select  top 1 
Complaint_Type,count(*) as total_complaints 
from PG_fact_complaints
group by Complaint_Type
order by total_complaints desc

/* generate cummulative monthly revenue */
SELECT 
    year,
    month,
    monthly_revenue,
    SUM(monthly_revenue) OVER (ORDER BY year, month) AS cumulative_revenue
FROM
(
    SELECT 
        YEAR(Payment_Date) AS year,
        MONTH(Payment_Date) AS month,
        SUM(Amount_Paid) AS monthly_revenue
    FROM PG_fact_payments
    WHERE payment_status = 'Paid'
    GROUP BY 
        YEAR(Payment_Date), 
        MONTH(Payment_Date)
) t;

/* find properties where expenses are higher than revenue */
SELECT 
    r.Property_ID,
    ISNULL(r.revenue, 0) AS revenue,
    ISNULL(e.expenses, 0) AS expenses
FROM 
(
    SELECT 
        b.Property_ID,
        SUM(p.Amount_Paid) AS revenue
    FROM PG_fact_payments p
    JOIN PG_fact_bookings b 
        ON p.Booking_ID = b.Booking_ID
    WHERE p.Payment_Status = 'Paid'
    GROUP BY b.Property_ID
) r
LEFT JOIN 
(
    SELECT 
        Property_ID,
        SUM(Amount) AS expenses
    FROM PG_fact_expenses
    GROUP BY Property_ID
) e
ON r.Property_ID = e.Property_ID
/* where ISNULL(e.expenses,0)>ISNULL(r.revenue,0) /*