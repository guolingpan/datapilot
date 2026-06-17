insert overwrite ads.ads_bi_coupon_active_pay_1d partition(dt= '${date_var}')

 with order_show AS
 (  
    SELECT  
      a.dt,
      a.app_language,
      a.country_code,
      a.platform,
      if(a.reg_days = 0 ,'新用户','老用户') user_type,
      scene,
      coupon_id,
      product_id    sku_id,
      sku           product_id,
      bitmap_agg(a.user_id) AS order_unt,
      sum(     a.order_create_cnt) AS order_cnt
    FROM dwm.dwm_trade_wide_order_create_info_1d   a 
    WHERE a.dt  =  '${date_var}'
    AND coupon_id != ''
    AND sort       ='inapp'
    GROUP BY 1,2,3,4,5,6,7,8,9
),

temp1 AS
( 
    
    SELECT  
        a.dt,
        a.user_id,                 
        a.country_code,
        a.app_language,
        a.platform,
        if(b.dt = a.dt ,'新用户','老用户') user_type, 
        a.coupon_id,
        a.sku_id,
        c.gp_sku_id  as product_id,
        a.dollar                                   AS amount,
        a.order_no
    FROM dwd.dwd_trade_bs_order_view       a
    left join dim.dim_user_account_view    b  on a.user_id = b.user_id
    LEFT JOIN  dim.dim_mg_sku_product_view c   ON a.sku_id=c.id
    WHERE a.order_status IN ('2','5')
      AND a.dt = '${date_var}'
      AND a.coupon_id > 0
 ),

temp2 AS 
(      
      
    SELECT 
        a.dt,
        a.user_id,
        a.app_language,
        a.country_code,
        a.platform,
        if(b.dt = a.dt ,'新用户','老用户') user_type, 
        get_json_object(a.event_extra,  '$.scene') as scene,
        get_json_object(a.event_extra,  '$.coupon_id') as coupon_id,
        get_json_object(a.event_extra,  '$.order_no') as order_no,
        get_json_object(a.event_extra,  '$.dollar') as dollar
    FROM dwd.dwd_flow_app_event_all_view   a
    left join dim.dim_user_account_view    b  on a.user_id = b.user_id
    WHERE event_name IN ('pay_success')  AND  a.dt  = '${date_var}'   AND get_json_object(event_extra, '$.coupon_id')  !=''
    GROUP BY 1,2,3,4,5,6,7,8,9,10
 ),

pay_user AS
(
SELECT  
  a.dt,
  b.country_code,
  a.app_language,
  a.platform,
  a.user_type,
  a.coupon_id,
  a.sku_id,
  a.product_id,
  b.scene ,
  bitmap_agg(a.user_id)  AS pay_unt,
  COUNT(a.user_id)  AS pay_cnt,
  SUM(a.amount) AS amount
  FROM  temp1 a 
  LEFT JOIN  temp2  b ON a.user_id =b.user_id and a.coupon_id=b.coupon_id  AND a.dt=b.dt and a.user_type = b.user_type
  GROUP BY 1,2,3,4,5,6,7,8,9
)

, temp as (
    SELECT
          coalesce(a.country_code,b.country_code,'')   country_code,
          coalesce(a.app_language,b.app_language,'')   app_language,
          coalesce(a.platform ,b.platform ,'')         platform ,
          coalesce(a.coupon_id,b.coupon_id,'')         coupon_id,
          coalesce(a.user_type,b.user_type,'')         user_type,
          coalesce(a.scene,b.scene,'')                 scene,
          coalesce(a.sku_id,b.sku_id,'')               sku_id,
          coalesce(a.product_id,b.product_id,'')       product_id,
          c.coupon_name,
          bitmap_union(a.order_unt)      order_unt,
          ifnull(max(a.order_cnt),0)     order_cnt,
          bitmap_union(b.pay_unt)        pay_unt,
          ifnull(max(b.pay_cnt),0)       pay_cnt,
          ifnull(max(b.amount),0)        amount
      FROM order_show a  
      FULL JOIN   pay_user  b ON a.dt=b.dt AND a.country_code=b.country_code AND a.app_language=b.app_language AND a.platform =b.platform AND a.coupon_id=b.coupon_id AND a.user_type=b.user_type 
      AND a.scene=b.scene  AND a.sku_id=b.sku_id AND a.product_id=b.product_id
      left join (SELECT DISTINCT  id, coupon_name  FROM dim.dim_mg_coupon_view)  c  on coalesce(a.coupon_id,b.coupon_id) = c.id
      group by 1,2,3,4,5,6,7,8,9
)
select  
'${date_var}'  dt,
md5(concat_ws('-',a.country_code,a.app_language,a.platform,a.coupon_id,a.user_type,a.scene,a.sku_id,a.product_id)) md5_key,
a.*,
b.coupon_type
from temp   a 
left join  dim.dim_mg_coupon_view  b on a.coupon_id = b.id;