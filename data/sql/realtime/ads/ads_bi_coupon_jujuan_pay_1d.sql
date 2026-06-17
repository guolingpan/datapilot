insert overwrite ads.ads_bi_coupon_jujuan_pay_1d partition(dt = '${date_var}')

with reel_play AS (
    SELECT 
        a.dt,
        a.country_code, 
        a.app_language,
        a.platform ,
        if(c.dt = a.dt ,'新用户','老用户') user_type,
        b.id                                          AS h5_link_id,
        b.link_address                                AS h5_address,
        get_json_object(event_extra, '$.coupon_id')   AS coupon_id,
        /* 播放人数：该链接下 seconds>0 的用户数 */
        bitmap_agg(if(get_json_object(event_extra, '$.seconds') >0,a.user_id,null))          AS play_uv,
        /* 有效播放人数：seconds>=5 */
        bitmap_agg(if(get_json_object(event_extra, '$.seconds')>=5,a.user_id,null))             AS eff_play_uv,
        SUM(get_json_object(a.event_extra, '$.seconds'))                                 AS play_time,
        bitmap_agg(get_json_object(a.event_extra, '$.reel_id') )                          AS play_reel,
       count(Distinct  concat(get_json_object(event_extra, '$.reel_id'), '_', get_json_object(event_extra, '$.episode'))) AS episode_cnt,
       bitmap_agg(if(get_json_object(a.event_extra, '$.episode') >= d.total_episodes,a.user_id,null))         finish_uv
    FROM dwd.dwd_flow_app_event_all_view       a
    JOIN dim.dim_mg_link_generation_view               b  ON get_json_object(event_extra, 'h5_link_id')  = b.id
    left join dim.dim_user_account_view        c  on a.user_id = c.user_id
    left join dim.dim_short_play_id_info       d  on get_json_object(event_extra, '$.reel_id') = d.short_play_code
    WHERE a.event_name = 'play_time_real'
      AND coalesce(b.link_address, '') != ''
      AND a.dt = '${date_var}'
    GROUP BY  1,2,3 ,4,5,6,7,8
)

/* 订单创建 UV（如需纳入漏斗，可联到 res；本例先保留） */
, order_create AS (
    SELECT
        a.dt,
        a.country_code,
        a.app_language,
        a.platform,
        if(reg_days = 0 ,'新用户','老用户') user_type,
        h5_address,
        coupon_id,
        bitmap_agg(a.user_id) AS order_uv,
        sum(order_create_cnt)  AS order_cnt
    FROM dwm.`dwm_trade_wide_order_create_info_1d`   a 
    WHERE a.dt =  '${date_var}'  AND coalesce(h5_address, '') LIKE  'https://activity.flareflow.tv/index.html#/h5Link/FULL%'
    GROUP BY  1,2,3,4,5,6,7
)

/* 每个 H5 链路配置的券名（从 content 数组里抽出 type=4 的券） */
, link_coupon_name AS (
    SELECT 
        link_address,
        link_title,
        get_json_object(get_json_object(item, '$.details'), '$.couponName') AS coupon_name
    FROM dim.dim_mg_link_generation_view,
    LATERAL UNNEST(
        cast(parse_json(content) as ARRAY<VARCHAR(65533)>)
    ) AS t(item)
    where get_json_object(item,'$.type') = 4
    group by 1,2,3
)

/* 券ID <-> 券名 映射 */
, coupon_name_id AS (
    SELECT DISTINCT
        id,
        coupon_name,
        coupon_type
    FROM dim.dim_mg_coupon_view
)

/* 使用剧券成功支付的订单（东八区按日聚合） */
, coupon_id_pay AS (
    SELECT
        a.dt,
        a.user_id,
        a.country_code,
        a.app_language ,
        a.platform,
        if(b.dt = a.dt ,'新用户','老用户') user_type,
        a.coupon_id,
        a.dollar                                    AS amount
    FROM  dwd.dwd_trade_bs_order_view     a
    left join dim.dim_user_account_view   b  on a.user_id = b.user_id
    WHERE  a.order_status IN ('2','5')
      AND date(a.pay_time) >=  '${date_var}'
      AND date(a.pay_time) <=  '${date_var}'
      AND a.coupon_id > 0
)

/* 付款成功（按 H5 链路 & 日） */
, pay_success AS (
    SELECT
        c.link_address AS h5_address,
        p.dt,
        p.coupon_id,
        p.country_code,
        p.app_language,
        p.platform,
        p.user_type,
        bitmap_agg(p.user_id) AS pay_uv,
        count()        AS pay_cnt,
        sum(p.amount)  AS amount
    FROM coupon_id_pay p
    INNER JOIN coupon_name_id   b ON p.coupon_id   = b.id
    INNER JOIN link_coupon_name c ON b.coupon_name = c.coupon_name
    GROUP BY  1,2,3,4,5,6,7
)

,temp as ( 

    SELECT 
        coalesce(a.h5_address,c.h5_address,d.h5_address,'')        h5_address,
        coalesce(a.country_code,c.country_code,d.country_code,'')  country_code,
        coalesce(a.app_language,c.app_language,d.app_language,'')  app_language,
        coalesce(a.platform,c.platform,d.platform,'')              platform,
        coalesce(a.coupon_id,c.coupon_id,d.coupon_id,'')           coupon_id,
        coalesce(a.user_type,c.user_type,d.user_type,'')           user_type,
        g.id,
        g.link_title,
        h.coupon_name,
        h.coupon_type,
        bitmap_union(a.play_uv)         play_uv          ,
        bitmap_union(a.eff_play_uv)     eff_play_uv      ,
        ifnull(max(a.play_time),0)      play_time        ,
        bitmap_union(a.play_reel)       play_reel        ,
        ifnull(max(a.episode_cnt),0)    episode_cnt      ,
        bitmap_union(a.finish_uv)       finish_uv        ,
        bitmap_union(c.order_uv)        order_uv         ,
        ifnull(max(c.order_cnt),0)      order_cnt        ,
        bitmap_union(d.pay_uv)          pay_uv           ,
        ifnull(max(d.pay_cnt),0)        pay_cnt          ,
        ifnull(max(d.amount),0)         amount           
    FROM  reel_play  a
    FULL JOIN order_create c ON a.dt = c.dt AND a.h5_address = c.h5_address   AND a.country_code=c.country_code AND a.app_language=c.app_language AND a.platform=c.platform  AND a.coupon_id=c.coupon_id  and a.user_type = c.user_type
    FULL JOIN pay_success  d ON a.dt = d.dt AND a.h5_address = d.h5_address   AND a.country_code=d.country_code AND a.app_language=d.app_language AND a.platform=d.platform  AND a.coupon_id=d.coupon_id  and a.user_type = d.user_type
    LEFT JOIN dim.dim_mg_link_generation_view g ON coalesce(a.h5_address,c.h5_address,d.h5_address) = g.link_address   
    LEFT join coupon_name_id                  h on coalesce(a.coupon_id,c.coupon_id,d.coupon_id) = h.id
    group by 1,2,3,4,5,6,7,8,9,10 

)
select 
'${date_var}'  dt,
md5(concat_ws("-",h5_address,country_code,app_language,platform,coupon_id,user_type)) md5_key,
*
from  temp


 