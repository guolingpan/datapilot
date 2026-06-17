delete from ads.ads_bi_activity_sku_ltv_info where dt>=date_sub('${date_var}',interval 30 day ) and dt<='${date_var}';
insert into ads.ads_bi_activity_sku_ltv_info
with base as(
    select a1.dt,
           ifnull(a1.activity_id,'') as activity_id,
           ifnull(a1.activity_name,'') as activity_name,
           ifnull(a1.country_code,'') as country_code,
           ifnull(a1.app_language,'') as app_language,
           ifnull(a1.platform,'') as platform,
           ifnull(a1.sku_id,'') as sku_id,
           ifnull(a1.product_id,'') as product_id,
           ifnull(a1.product_name,'') as product_name,
           ifnull(a1.user_id,'') as user_id,
           a1.pay_cnt,
           a1.pay_amt
    from ads.ads_bi_activity_sku_ltv_info_mid a1
    where dt >= date_sub('${date_var}', interval 30 day) and dt <= '${date_var}'
),revenue as (
    select dt, type, user_id, sum(pay_amt) as pay_amt
    from(
        select dt,1 as type,user_id ,pay_amt
        from dwm.dwm_trade_user_order_1d
        where dt >= date_sub('${date_var}', interval 30 day) and dt <= '${date_var}' and order_status in (2,5)
        union all
        select dt,2 as type,user_id ,pay_amt
        from dwm.dwm_trade_user_subscribe_1d
        where dt >= date_sub('${date_var}', interval 30 day) and dt <= '${date_var}' and status in (1,2,5)
        union all
        select dt,3 as type,user_id,ecpm as pay_amt
        from dwm.dwm_ad_user_ad_revenue_1d
        where dt >= date_sub('${date_var}', interval 30 day) and dt <= '${date_var}'
    )t
    group by 1,2,3
)
select p.dt,md5(concat_ws('_',p.activity_id,p.activity_name,p.country_code,p.app_language,p.platform,p.sku_id,p.product_id,p.product_name,rr.audiences_ids
    )) as md5_key,
       p.activity_id,p.activity_name,p.country_code,p.app_language,p.platform,p.sku_id,p.product_id,p.product_name,rr.audiences_ids,
       p.pay_unt,
       p.pay_cnt,
       p.pay_amt,
       lt1_pay_unt,
       lt1_revenue,
       lt1_3_pay_unt,
       lt1_3_revenue,
       lt1_7_pay_unt,
       lt1_7_revenue,
       lt1_15_pay_unt,
       lt1_15_revenue,
       lt1_30_pay_unt,
       lt1_30_revenue,
       now() as etl_tm
from(
    select dt,activity_id,activity_name,country_code,app_language,platform,sku_id,product_id,product_name,
           bitmap_agg(user_id) as pay_unt,sum(pay_cnt) as pay_cnt,sum(pay_amt) as pay_amt
    from base a1
    group by 1,2,3,4,5,6,7,8,9
)p
left join(
    select b1.dt,b1.activity_id,b1.activity_name,b1.country_code,b1.app_language,b1.platform,b1.sku_id,b1.product_id,b1.product_name,
           bitmap_agg(if(type in(1,2) and datediff(p1.dt,b1.dt)=1,p1.user_id,null)) as lt1_pay_unt,
           sum(if(datediff(p1.dt,b1.dt)=1,p1.pay_amt,0))                            as lt1_revenue,
           bitmap_agg(if(type in(1,2) and datediff(p1.dt,b1.dt)<=3,p1.user_id,null)) as lt1_3_pay_unt,
           sum(if(datediff(p1.dt,b1.dt)<=3,p1.pay_amt,0))                            as lt1_3_revenue,
           bitmap_agg(if(type in(1,2) and datediff(p1.dt,b1.dt)<=7,p1.user_id,null))  as lt1_7_pay_unt,
           sum(if(datediff(p1.dt,b1.dt)<=7,p1.pay_amt,0))                             as lt1_7_revenue,
           bitmap_agg(if(type in(1,2) and datediff(p1.dt,b1.dt)<=15,p1.user_id,null)) as lt1_15_pay_unt,
           sum(if(datediff(p1.dt,b1.dt)<=15,p1.pay_amt,0))                            as lt1_15_revenue,
           bitmap_agg(if(type in(1,2) and datediff(p1.dt,b1.dt)<=30,p1.user_id,null))  as lt1_30_pay_unt,
           sum(if(datediff(p1.dt,b1.dt)<=30,p1.pay_amt,0))                             as lt1_30_revenue
    from base b1
    left join revenue p1 on b1.user_id=p1.user_id and p1.dt>b1.dt
    group by 1,2,3,4,5,6,7,8,9
) c on p.dt=c.dt and p.activity_id=c.activity_id and p.activity_name=c.activity_name and p.country_code=c.country_code
       and p.app_language=c.app_language and p.platform=c.platform and p.sku_id=c.sku_id and p.product_id=c.product_id
       and p.product_name=c.product_name
left join (
    select ifnull(activity_id,'') as activity_id, audiences_ids
    from(
    select cast(parse_json(extend_field) -> 'campaignId' as bigint) as activity_id,audiences_ids,
    row_number() over(partition by cast(parse_json(extend_field) -> 'campaignId' as bigint) order by update_time desc,id desc ) rn
    from dim.dim_resource_recommend_view
    )t1
    where rn=1
) rr on p.activity_id=rr.activity_id;