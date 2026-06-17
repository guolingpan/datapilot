-- ads_bi_audiences_event_user_group_mid2,需要全表更新
insert overwrite ads.ads_bi_audiences_event_user_group_mid2
with pay as (
    select a1.dt,a1.type,a1.order_no,user_id,a1.product_id,pay_amt,renewal_count,a2.template_id,a3.renewal_pay_amt,
           b1.gp_sku_id,b1.product_name,b2.subscription_template_id,b2.sku_id,b2.name,b2.subscription_id,c1.fid
    from(
        select dt,2 as type,order_no,user_id,product_id,real_dollar as pay_amt,renewal_count
        from dwd.dwd_trade_subscription_user_view
        where dt>='2025-07-02' and status in(1,2,5) and create_time>='2025-07-02 21:30:00' and
             first_subscription =1 -- 首订的订单
    )a1
    left join(
        select dt, order_no,template_id
        from(
            select dt,order_no,template_id,row_number() over(partition by order_no order by lst_tm desc) rn
            from dwm.dwm_trade_user_pay_success_1d
            where dt>='2025-07-02'
        )pay1
        where rn=1
    )a2 on a1.order_no =a2.order_no
    left join (-- 续订金额
        select first_subscription_order_no as fst_sub_order_no ,sum(real_dollar) as renewal_pay_amt
        from dwd.dwd_trade_subscription_user_view
        where dt>='2025-07-02' and status in(1,2,5) and create_time>='2025-07-02 21:30:00'
              and first_subscription!=1
        group by 1
    )a3 on a1.order_no=a3.fst_sub_order_no
    left join dim.dim_inapp_sku_product_view b1 on a1.type=1 and a1.product_id=b1.product_id
    left join dim.dim_sub_product_info_view b2 on a1.type=2 and a1.product_id=b2.product_id
    left join dim.dim_sku_model_config_view c1 on a2.template_id=c1.id
)
select dt,md5(concat_ws('_',country_code,reg_country_code,platform,monetization_id,audience_id,reg_dt,is_new,is_sub,
                inapp_template_id,sub_template_id,sku_id,product_id,product_name,renewal_count)) as md5_key,
       country_code,reg_country_code,platform,monetization_id,audience_id,reg_dt,is_new,is_sub,inapp_template_id,
       sub_template_id,sku_id,product_id,product_name,renewal_count,unt,pay_amt,pay_cnt,renewal_pay_amt,now() as etl_tm
from(
    select a.dt,
           a.country_code,a.reg_country_code,a.platform,a.monetization_id,a.audience_id,a.reg_dt,a.is_new,a.is_sub,
           if(pay.type=1,pay.fid,null) as inapp_template_id,if(pay.type=2,pay.subscription_template_id,null) as sub_template_id,
           if(pay.type=1,pay.gp_sku_id,pay.sku_id) as sku_id,
           if(pay.type=2,pay.subscription_id,'') as product_id,
           case pay.type
                when 1 then pay.product_name
                when 2 then pay.name
           else '' end as product_name,
           renewal_count,
           bitmap_agg(a.user_id) as unt,
           count(1) as pay_cnt,sum(pay.pay_amt) as pay_amt,sum(renewal_pay_amt) as renewal_pay_amt
    from ads.ads_bi_audiences_event_user_group_mid1 a
    join pay on a.order_no=pay.order_no and a.user_id=pay.user_id
    group by 1,2,3,4,5,6,7,8,9,10,11,12,13,14,15
)t1;