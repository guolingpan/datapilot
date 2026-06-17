insert overwrite dws.dws_trade_user_first_activity_1d partition (dt='${date_var}')
with activity_sub_user as (
    select
          a1.dt as pay_dt,
          a1.user_id as user_id,
          COALESCE(a1.activity_id,a2.activity_id,'') as activity_id,
          activity_name,-- 这里不处理''
          COALESCE(a1.country_code,a2.country_code,'') as country_code,
          COALESCE(a1.app_language,a2.app_language,'') as app_language,
          COALESCE(a1.platform,a2.platform,'') as platform,
          COALESCE(a1.app_version,a2.app_version,'') as app_version,
          coalesce(a1.sku_id,b2.sku_id)  as sku_id,   -- 商品名称,先取业务表，取不到再去取配置表
          cast(b2.subscription_id as string)   as product_id,
          b2.name  as product_name,
          a1.offer_id as  offer_id,
	  	  a1.order_no  as order_no ,
	  	  a1.pay_amt as pay_amt,
	  	  a1.first_subscription,
          a1.first_subscription_order_no
     from(
        select dt,2 as type,order_no,user_id,cast(product_id as string) as product_id,real_dollar as pay_amt  ,first_subscription,country_code,
            app_language, platform,activity_id,offer_id,app_version,first_subscription_order_no,sku_id
        from dwd.dwd_trade_subscription_user_view
        where dt='${date_var}' and status in(1,2,5)
    )a1
   left  join(
        select dt,order_no,country_code,app_language,platform,sku_id,activity_id,activity_name,app_version
        from(
            select dt,order_no,country_code,app_language,platform,sku as sku_id,activity_id,activity_name,app_version,
                   row_number() over(partition by order_no order by lst_tm ,order_no,country_code,app_language,platform,sku,activity_id,activity_name) rn
            from dwm.dwm_trade_user_pay_success_1d
            where dt>=date_sub('${date_var}',interval 1 day ) and dt<= date_add('${date_var}',interval 1 day)
                 and activity_id is not null and cast(activity_id as string )!=''
        )pay1
        where rn=1
    )a2 on a1.order_no =a2.order_no
    left join dim.dim_sub_product_info_view b2 on a1.product_id=b2.product_id
    where ( first_subscription=1 and a1.activity_id is not null and cast(a1.activity_id as string )!='')
    or (a1.first_subscription=2 and a2.activity_id is not null and cast(a2.activity_id as string )!='' and a1.activity_id is  null )
),activity_iap_user as(
    select
          a1.dt as pay_dt,
          a1.user_id as user_id,
          COALESCE(a1.activity_id, a2.activity_id, '') as activity_id,
          activity_name,-- 这里不处理'',
          COALESCE(a1.country_code, a2.country_code, '')  as country_code,
          COALESCE(a1.app_language,a2.app_language,'') as app_language,
          COALESCE(a1.platform,a2.platform,'') as platform ,
          COALESCE(a1.app_version,a2.app_version,'') as app_version ,
          COALESCE(a1.sku1_id,b1.gp_sku_id)  as sku_id,   -- 商品名称 先取业务表，取不到再去取配置表
          cast(a1.product_id as string)   as product_id,
          b1.product_name as  product_name,
          a1.offer_id as  offer_id,
	   	  a1.order_no  as order_no ,
	  	  a1.pay_amt as pay_amt,
	  	  a1.first_subscription,
          a1.first_subscription_order_no
    from(
        select dt,1 as type,order_no,user_id,cast(sku_id as string) as product_id,dollar as pay_amt ,0 as first_subscription,
        country_code,app_language, platform,activity_id,'' as offer_id,app_version,'' as first_subscription_order_no,sku1_id
        from dwd.dwd_trade_bs_order_view
        where dt='${date_var}' and order_status in(2,5)
    )a1
   left  join(
        select dt,order_no,country_code,app_language,platform,sku_id,activity_id,activity_name,app_version
        from(
            select dt,order_no,country_code,app_language,platform,sku as sku_id,activity_id,activity_name,app_version,
                   row_number() over(partition by order_no order by lst_tm ,order_no,country_code,app_language,platform,sku,activity_id,activity_name) rn
            from dwm.dwm_trade_user_pay_success_1d
            where dt>=date_sub('${date_var}',interval 1 day ) and dt<= date_add('${date_var}',interval 1 day)
                 and activity_id is not null and cast(activity_id as string )!=''
        )pay1
        where rn=1
    )a2 on a1.order_no =a2.order_no
    left join dim.dim_inapp_sku_product_view b1 on  a1.product_id=b1.product_id
    where COALESCE(a1.activity_id, a2.activity_id, '')  !=''
)
select dt,
       md5(concat_ws('_',t1.type,t1.user_id,t1.activity_id,coalesce(t1.activity_name,b.link_title,c.campaign_name),t1.country_code,t1.app_language,t1.platform,t1.app_version,t1.sku_id,
                   t1.product_id,t1.product_name,t1.offer_id,t1.order_no,t1.first_subscription,t1.first_subscription_order_no)) md5_key,
       t1.type,
       t1.user_id,
       t1.activity_id,
       coalesce(t1.activity_name,b.link_title,c.campaign_name) as activity_name,
       t1.country_code,
       t1.app_language,
       t1.platform,
       t1.app_version,
       t1.sku_id,
       t1.product_id,
       t1.product_name,
       t1.offer_id,
       t1.order_no,
       t1.first_subscription,
       t1.first_subscription_order_no,
       count(1) as pay_cnt,
       sum(t1.pay_amt) as pay_amt,
       now() as etl_tm
from (
select pay_dt as dt,2 as type,user_id,activity_id,activity_name,country_code,app_language,platform,app_version,sku_id,product_id,product_name,offer_id,order_no,pay_amt,first_subscription,first_subscription_order_no
from activity_sub_user
union all
select pay_dt as dt,1 as type,user_id,activity_id,activity_name,country_code,app_language,platform,app_version,sku_id,product_id,product_name,offer_id,order_no,pay_amt,first_subscription,first_subscription_order_no
from activity_iap_user
)t1
left join dim.dim_mg_marketing_link_view b on t1.activity_id=b.id
left join dim.dim_mg_marketing_campaign_view c on t1.activity_id=c.id
group by 1,2,3,4,5,6,7,8,9,10,11,12,13,14,15,16,17;