insert overwrite ads.`ads_bi_coupon_id_pay_1d` partition(dt = '${date_var}')

with coupon_show AS
( 
    SELECT
        a.dt,
        a.country_code,
        a.app_language,
        a.platform,
        if(b.dt = a.dt ,'新用户','老用户') user_type,
        get_json_object(event_extra, '$.coupon_id')    AS coupon_id,
        bitmap_agg(if(event_name = 'bf_act_entry_show_all',a.user_id,null))   AS show_uv,
        COUNT(     if(event_name = 'bf_act_entry_show_all',a.user_id,null))   AS show_pv,
        bitmap_agg(if(event_name = 'bf_act_entry_click_all',a.user_id,null))   click_uv,
        COUNT(     if(event_name = 'bf_act_entry_click_all',a.user_id,null))   click_pv
    FROM dwd.dwd_flow_app_event_all_view  a 
    left join dim.dim_user_account_view   b  on a.user_id = b.user_id
    WHERE event_name IN ('bf_act_entry_show_all','bf_act_entry_click_all')
    AND a.dt = '${date_var}'
    AND get_json_object(event_extra, '$.coupon_id')  !=''
    GROUP BY 1,2,3,4,5,6
    
)


/* 订单创建 UV  */
, order_create AS (
    SELECT
         a.dt,
         a.country_code,
         a.app_language,
         a.platform,
         if(b.dt = a.dt ,'新用户','老用户')                  user_type,
         get_json_object(event_extra, '$.coupon_id')        coupon_id,
        bitmap_agg(a.user_id) AS order_uv,
        COUNT(1)  AS order_cnt
    FROM dwd.dwd_flow_app_event_all_view  a
    left join dim.dim_user_account_view   b  on a.user_id = b.user_id
    WHERE event_name = 'order_show'  AND  a.dt  = '${date_var}'
    GROUP BY  1,2,3,4,5,6
),

pay_user AS 
(   
    SELECT
        a.dt,
        a.country_code,
        a.app_language,
        a.platform,
        if(b.dt = a.dt ,'新用户','老用户')                  user_type,
        a.coupon_id,
        COUNT(1)   AS pay_cnt,
        bitmap_agg(a.user_id)                             AS pay_unt,
        SUM(real_dollar)                                    AS amount
    FROM dwd.dwd_trade_subscription_user_view a
    left join dim.dim_user_account_view       b  on a.user_id = b.user_id
    WHERE a.is_test = '2'
      AND a.status IN ('1','2','5')
      AND date(a.create_time) >= '${date_var}'
      AND date(a.create_time) <=   '${date_var}'
      AND a.coupon_id > 0
    GROUP BY 1,2,3,4,5,6
 )

,temp as (
    SELECT
    coalesce(a.country_code, b.country_code ,c.country_code,'')  country_code,
    coalesce(a.app_language, b.app_language ,c.app_language,'')  app_language,
    coalesce(a.platform    , b.platform     ,c.platform,'')      platform,
    coalesce(a.coupon_id   , b.coupon_id    ,c.coupon_id,'')     coupon_id,
    coalesce(a.user_type   , b.user_type    ,c.user_type,'')     user_type,
    d.coupon_name,
    bitmap_union(a.show_uv)  show_uv,
    max(a.show_pv)           show_pv,
    bitmap_union(a.click_uv) click_uv,
    max(a.click_pv)          click_pv,
    bitmap_union(b.order_uv) order_uv,
    max(b.order_cnt)         order_cnt,
    bitmap_union(c.pay_unt)  pay_unt,
    max(c.pay_cnt)           pay_cnt,
    max(c.amount)            amount
    FROM coupon_show a
    FULL JOIN order_create b ON a.dt = b.dt  AND a.country_code=b.country_code AND a.app_language=b.app_language AND a.platform=b.platform AND a.coupon_id=b.coupon_id AND a.user_type=b.user_type
    FULL JOIN pay_user     c ON a.dt = c.dt  AND a.country_code=c.country_code AND a.app_language=c.app_language AND a.platform=c.platform AND a.coupon_id=c.coupon_id AND a.user_type=c.user_type
    LEFT JOIN ( SELECT DISTINCT  id, coupon_name  FROM dim.dim_mg_coupon_view
    )                  d  on coalesce(a.coupon_id,b.coupon_id,c.coupon_id) = d.id

    group by 1,2,3,4,5,6
)
select 
'${date_var}' dt, 
md5(concat_ws('-',a.country_code,a.app_language,a.platform,a.coupon_id,a.user_type))  md5_key,
a.*,
b.coupon_type
from temp a 
left join dim.dim_mg_coupon_view b on a.coupon_id = b.id;