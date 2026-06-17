insert overwrite ads.ads_bi_coupon_scene_pay_1d partition(dt='${date_var}')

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
      product_id,
      sku,
      bitmap_agg(a.user_id)                        AS order_unt,
      sum(order_create_cnt)                        AS order_cnt
    FROM dwm.`dwm_trade_wide_order_create_info_1d` a
    WHERE a.dt = '${date_var}'
    AND coupon_id  !=''
    AND sort        ='subscribe'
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
        if(c.dt = a.dt ,'新用户','老用户') user_type,
        a.coupon_id,
        a.product_id,
        a.real_dollar                                   AS amount,
        order_no
    FROM dwd.dwd_trade_subscription_user_view a
    left join dim.dim_user_account_view       c  on a.user_id = c.user_id
    WHERE a.is_test = '2'
      AND a.status IN ('1','2','5')
      AND date(a.create_time) >= '${date_var}'
      AND date(a.create_time) <=  '${date_var}'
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
         if(reg_days = 0 ,'新用户','老用户') user_type,
         scene,
         coupon_id,
         order_no,
         pay_amt
       FROM dwm.dwm_trade_user_pay_success_1d    a
       WHERE  a.dt  = '${date_var}'  AND coupon_id !=''
       GROUP BY 1,2,3,4,5,6,7,8,9,10
 ),

pay_user AS
(
    SELECT  
        a.dt,
        a.country_code,
        a.app_language,
        a.platform,
        a.user_type,
        a.coupon_id,
        a.product_id,
        b.scene ,
        bitmap_agg(a.user_id)  AS pay_unt,
        COUNT(a.user_id)  AS pay_cnt,
        SUM(a.amount) AS amount
    FROM  temp1 a 
    LEFT JOIN  temp2  b ON a.user_id =b.user_id and a.coupon_id=b.coupon_id  AND a.dt=b.dt   AND a.user_type=b.user_type
    GROUP BY 1,2,3,4,5,6,7,8
)

,temp as ( 
    SELECT
        coalesce(a.country_code,b.country_code,'') country_code,
        coalesce(a.app_language,b.app_language,'') app_language,
        coalesce(a.platform    ,b.platform,'') platform,
        coalesce(a.coupon_id   ,b.coupon_id,'') coupon_id,
        coalesce(a.scene       ,b.scene,'') scene,
        d.subscription_id                sku_id,
        d.sku_id                         product_id,
        coalesce(a.user_type   ,b.user_type,'') user_type,
        c.coupon_name,
        bitmap_union(a.order_unt)    order_unt,
        max(a.order_cnt)             order_cnt,
        bitmap_union(b.pay_unt)      pay_unt,
        max(b.pay_cnt)               pay_cnt,
        max(b.amount)                amount
    FROM order_show a  
    FULL JOIN   pay_user  b ON a.dt=b.dt AND a.country_code=b.country_code AND a.app_language=b.app_language AND a.platform =b.platform AND a.coupon_id=b.coupon_id AND a.scene=b.scene AND a.product_id=b.product_id AND a.user_type=b.user_type
    LEFT join (
      SELECT DISTINCT id,coupon_name  FROM dim.dim_mg_coupon_view 
    )  c  on coalesce(a.coupon_id,b.coupon_id) = c.id
    LEFT JOIN (
      SELECT DISTINCT subscription_id,product_id,sku_id  FROM dim.dim_sub_product_info_view
    )  d  ON coalesce(a.product_id,b.product_id)  =d.product_id
    group by 1,2,3,4,5,6,7,8,9
)

select 
'${date_var}',
md5(concat_ws('-',a.country_code,a.app_language,a.platform,a.coupon_id,a.scene,a.sku_id,a.product_id,a.user_type)) md5_key,
a.*,
b.coupon_type
from temp a
left join dim.dim_mg_coupon_view b on a.coupon_id = b.id;