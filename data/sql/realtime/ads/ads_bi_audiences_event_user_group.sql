-- 每日脚本
insert overwrite ads.ads_bi_audiences_event_user_group partition (dt='${date_var}')
with pay as (
    select a1.dt,a1.user_id,
           if(a1.type=1,c1.fid,null) as inapp_template_id,if(a1.type=2,b2.subscription_template_id,null) as sub_template_id,
           if(a1.type=1,b1.gp_sku_id,b2.sku_id) as sku_id,
           count(1) as pay_cnt,sum(a1.pay_amt) as pay_amt
    from(
        select dt,1 as type,order_no,user_id,sku_id as product_id,dollar as pay_amt
        from dwd.dwd_trade_bs_order_view
        where dt>='2025-07-02' and order_status in(2,5) and pay_time>='2025-07-02 21:30:00'
        union all
        select dt,2 as type,order_no,user_id,product_id,real_dollar as pay_amt
        from dwd.dwd_trade_subscription_user_view
        where dt>='2025-07-02' and status in(1,2,5) and create_time>='2025-07-02 21:30:00'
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
    left join dim.dim_inapp_sku_product_view b1 on a1.type=1 and a1.product_id=b1.product_id
    left join dim.dim_sub_product_info_view b2 on a1.type=2 and a1.product_id=b2.product_id
    left join ods.ods_mg_sku_model_config c1 on a2.template_id=c1.id
    group by 1,2,3,4,5
),sc as (
    select a.dt,get_json_object(a.event_extra,'$.countryCode') as country_code,a.monetization_id,a.audience_id,a.user_id,
           a.event_time
    from dwd.dwd_flow_app_audiences_event_view a
    where a.dt='${date_var}' and
          a.dt>='2025-07-02' and a.event_time>='2025-07-02 21:30:00'
    -- and a.monetization_id in(100292,100293,100294)
    group by 1,2,3,4,5,6
)
select dt,
       md5(concat_ws(
           '_',country_code,reg_country_code,platform,monetization_id,audience_id,reg_dt,is_sub,inapp_template_id,sub_template_id,sku_id)
           ) as md5_key,
       country_code,
       reg_country_code,
       platform,
       monetization_id,
       audience_id,
       reg_dt,
       is_sub,
       inapp_template_id,
       sub_template_id,
       sku_id,
       unt,
       pay_unt ,
       pay_amt ,
       pay_cnt,
       now() as etl_tm
from(
    select main.dt,main.country_code,main.reg_country_code,main.platform,main.monetization_id,main.audience_id,main.reg_dt,
           if(sub.user_id is not null,'是','否') as is_sub,pay.inapp_template_id,pay.sub_template_id,pay.sku_id,
           count(distinct main.user_id) as unt,
           count(distinct pay.user_id) as pay_unt,
           sum(pay_amt) as pay_amt,
           sum(pay_cnt) as pay_cnt
    from(
        select a.dt,a.country_code,a.monetization_id,a.audience_id,a.user_id,date(b.create_time) as reg_dt,
               b.country_code as reg_country_code,b.platform
        from sc a
        left join dim.dim_user_account_view b on a.user_id =b.user_id
        group by 1,2,3,4,5,6,7,8
    ) main
    left join pay on main.dt=pay.dt and main.user_id=pay.user_id
    left join(
        select sc1.dt,sc1.country_code,sc1.monetization_id,sc1.audience_id,sc1.user_id
        from (
            select dt,country_code,monetization_id,audience_id,user_id,min(event_time) as event_time
            from sc
            group by 1,2,3,4,5
            ) sc1 join dwd.dwd_trade_subscription_user_view su
            on su.status=1 and sc1.event_time>=su.start_time and sc1.event_time<=end_time and sc1.user_id=su.user_id
        group by 1,2,3,4,5
    ) sub on main.dt=sub.dt and main.country_code=sub.country_code and main.monetization_id=sub.monetization_id
             and main.audience_id=sub.audience_id and main.user_id=sub.user_id
    group by 1,2,3,4,5,6,7,8,9,10,11
)t2;