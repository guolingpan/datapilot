insert overwrite ads.ads_bi_activity_sku_info partition(dt='${date_var}')
with pay as (
    select a1.dt,
           ifnull(a2.activity_id,'') as activity_id,
           ifnull(a2.activity_name,'') as activity_name,
           ifnull(a2.country_code,'') as country_code,
           ifnull(a2.app_language,'') as app_language,
           ifnull(a2.platform,'') as platform,
           -- ifnull(a2.sku_id,'') as sku_id,
           case a1.type
                when 1 then b1.gp_sku_id
                when 2 then b2.sku_id
                else '' end as sku_id,
           case a1.type
                when 1 then a1.product_id
                when 2 then b2.subscription_id
                else '' end as product_id,
           case a1.type
                when 1 then b1.product_name
                when 2 then b2.name
                else '' end as product_name,
           bitmap_agg(a1.user_id) as pay_unt,
           count(1) as pay_cnt,
           sum(pay_amt) as pay_amt
    from(
        select dt,1 as type,order_no,user_id,sku_id as product_id,dollar as pay_amt,0 as renewal_count
        from dwd.dwd_trade_bs_order_view
        where dt='${date_var}' and order_status in(2,5)
        union all
        select dt,2 as type,order_no,user_id,product_id,real_dollar as pay_amt,renewal_count
        from dwd.dwd_trade_subscription_user_view
        where dt='${date_var}' and status in(1,2,5)
    )a1
    join(
        select dt,order_no,country_code,app_language,platform,sku_id,activity_id,activity_name
        from(
            select dt,order_no,country_code,app_language,platform,sku as sku_id,activity_id,activity_name,
                   row_number() over(partition by order_no order by lst_tm desc,order_no,country_code,app_language,platform,sku,activity_id,activity_name) rn
            from dwm.dwm_trade_user_pay_success_1d
            where dt>=date_sub('${date_var}',interval 1 day ) and dt<=date_add('${date_var}',interval 1 day )
                  and activity_id is not null and cast(activity_id as string )!=''
        )pay1
        where rn=1
    )a2 on a1.order_no =a2.order_no
    left join dim.dim_inapp_sku_product_view b1 on a1.type=1 and a1.product_id=b1.product_id
    left join dim.dim_sub_product_info_view b2 on a1.type=2 and a1.product_id=b2.product_id
    group by 1,2,3,4,5,6,7,8,9
),create_order as (
    select a1.dt,
           ifnull(a1.activity_id,'') as activity_id,
           ifnull(a1.activity_name,'') as activity_name,
           ifnull(a1.country_code,'') as country_code,
           ifnull(a1.app_language,'') as app_language,
           ifnull(a1.platform,'') as platform,
           ifnull(a1.sku,'') as sku_id,
           coalesce (b1.product_id,b2.subscription_id,'') as product_id,
           coalesce (b1.product_name,b2.name,'') as product_name,
           bitmap_agg(a1.user_id) as order_create_unt,
           sum(a1.order_create_cnt) as order_create_cnt
    from dwm.dwm_trade_wide_order_create_info_1d a1
    left join dim.dim_inapp_sku_product_view b1 on a1.product_id=b1.product_id
    left join dim.dim_sub_product_info_view b2 on a1.product_id=b2.product_id
    where dt='${date_var}' and activity_id is not null and cast(activity_id as string)!=''
    	and order_create_cnt>0
    group by 1,2,3,4,5,6,7,8,9
), resource_recomend as (
    select ifnull(activity_id,'') as activity_id, audiences_ids
    from(
    select cast(parse_json(extend_field) -> 'campaignId' as bigint) as activity_id,audiences_ids,
    row_number() over(partition by cast(parse_json(extend_field) -> 'campaignId' as bigint) order by update_time desc,id desc ) rn
    from dim.dim_resource_recommend_view
    )t1
    where rn=1
)
select dt,md5(concat_ws('_',t1.activity_id,t1.activity_name,t1.country_code,t1.app_language,t1.platform,t1.sku_id,t1.product_id,t1.product_name))md5_key,
       t1.activity_id,t1.activity_name,t1.country_code,t1.app_language,t1.platform,t1.sku_id,t1.product_id,t1.product_name,rr.audiences_ids,
       order_create_unt,
       order_create_cnt,
       pay_unt,
       pay_cnt,
       pay_amt,
       now() as etl_tm
from(
    select coalesce(p.dt,c.dt) as dt,
           coalesce(p.activity_id,c.activity_id) as activity_id,
           coalesce(p.activity_name,c.activity_name) as activity_name,
           coalesce(p.country_code,c.country_code) as country_code,
           coalesce(p.app_language,c.app_language) as app_language,
           coalesce(p.platform,c.platform) as platform,
           coalesce(p.sku_id,c.sku_id) as sku_id,
           coalesce(p.product_id,c.product_id) as product_id,
           coalesce(p.product_name,c.product_name) as product_name,
           c.order_create_unt,
           c.order_create_cnt,
           p.pay_unt,
           p.pay_cnt,
           p.pay_amt
    from pay p
    full join create_order c
        on p.dt=c.dt and p.activity_id=c.activity_id and p.activity_name=c.activity_name and p.country_code=c.country_code
           and p.app_language=c.app_language and p.platform=c.platform and p.sku_id=c.sku_id and p.product_id=c.product_id
           and p.product_name=c.product_name
)t1
left join resource_recomend rr on t1.activity_id=rr.activity_id;