
with pay_info as (
    select
        a.*
        ,b.scene
    from (
        select
            user_id
            ,platform
            -- ,country_code
            ,REPLACE(order_no, '-refund', '') order_no
            ,sum(dollar)   pay_amt
        from  dwd.dwd_trade_bs_order_view
        where dt =  '2025-09-14'
        group by 1,2
    ) a
    left join dwm.dwm_trade_user_pay_success_1d  b  on a.order_no = b.order_no  and a.dt = b.dt
where b.order_no is null

limit 10;







)