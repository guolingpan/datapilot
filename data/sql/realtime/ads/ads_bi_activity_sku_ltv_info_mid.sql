insert overwrite ads.ads_bi_activity_sku_ltv_info_mid partition(dt='${date_var}')
select dt,md5(concat_ws('_',activity_id,activity_name,country_code,app_language,platform,sku_id,product_id,product_name,user_id)) as md5_key,
       activity_id,activity_name,country_code,app_language,platform,sku_id,product_id,product_name,user_id,pay_cnt,pay_amt,
       now() as etl_tm
from(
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
               a1.user_id,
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
                where dt>=date_sub('${date_var}',interval 1 day ) and dt<= date_add('${date_var}',interval 1 day)
                      and activity_id is not null and cast(activity_id as string )!=''
            )pay1
            where rn=1
        )a2 on a1.order_no =a2.order_no
        left join dim.dim_inapp_sku_product_view b1 on a1.type=1 and a1.product_id=b1.product_id
        left join dim.dim_sub_product_info_view b2 on a1.type=2 and a1.product_id=b2.product_id
        group by 1,2,3,4,5,6,7,8,9,10
)t1;