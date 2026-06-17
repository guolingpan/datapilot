insert overwrite ads.ads_bi_coupon_total_pay_1d partition(dt = '${date_var}')

/* ======= 剧券活动链路（按日口径）======= */
WITH  bf_act_show AS (
    SELECT
        dt,
        country_code,
        app_language,
        platform,
        if(reg_days = 0,'新用户','老用户') user_type,
        h5_address,
        /* UV：按 user_id 去重，按事件条件过滤 */
        bitmap_agg(CASE WHEN  event_name = 'bf_act_entry_show_all' THEN user_id ELSE NULL END)   AS show_uv,
        sum( CASE WHEN  event_name = 'bf_act_entry_show_all' THEN show_click_cnt ELSE NULL END)   AS show_pv,
        bitmap_agg(CASE WHEN  event_name = 'bf_act_entry_click_all' THEN user_id ELSE NULL END)   click_uv,
        sum( CASE WHEN  event_name = 'bf_act_entry_click_all' THEN show_click_cnt ELSE NULL END)   click_pv
    FROM dwm.dwm_market_user_bf_act_entry_show_click_all_1d
    WHERE h5_address LIKE 'https://activity.flareflow.tv/index.html#/h5Link/FULL%'
      AND event_name IN ('bf_act_entry_show_all','bf_act_entry_click_all')
      AND dt =  '${date_var}'
    GROUP BY 1,2,3,4,5,6
)
  
/* H5链路播放（带日维度） */
, reel_play AS (
    SELECT 
        a.dt,
        a.country_code, 
        a.app_language,
        a.platform,
         if(d.dt = a.dt ,'新用户','老用户') user_type,
        b.id                                          h5_link_id,
        b.link_address                                h5_address,
        /* 播放人数：该链接下 seconds>0 的用户数 */
        bitmap_agg(CASE WHEN get_json_object(event_extra, '$.seconds')>0 THEN a.user_id ELSE NULL END )          AS play_uv,
        /* 有效播放人数：seconds>=5 */
        bitmap_agg(CASE WHEN get_json_object(event_extra, '$.seconds')>=5 THEN a.user_id ELSE NULL END )         AS eff_play_uv,
        SUM(get_json_object(a.event_extra, '$.seconds'))                                                         AS play_time,
        bitmap_agg(get_json_object(a.event_extra, '$.reel_id') )                                                  AS play_reel,
        count( Distinct   concat(get_json_object(event_extra, '$.reel_id'), '_', get_json_object(event_extra, '$.episode'))) AS episode_cnt,
        bitmap_agg(if(get_json_object(a.event_extra, '$.episode') >= c.total_episodes,a.user_id,null))         finish_uv
    FROM dwd.dwd_flow_app_event_all_view        a
    JOIN dim.dim_mg_link_generation_view        b  ON  get_json_object(event_extra, 'h5_link_id') = b.id
    left join dim.dim_short_play_id_info        c  on  get_json_object(event_extra, '$.reel_id') = c.short_play_code
    left join dim.dim_user_account_view         d  on  a.user_id = d.user_id
    WHERE a.event_name = 'play_time_real'  AND coalesce(b.link_address, '') != ''  AND a.dt =  '${date_var}'
    GROUP BY  1,2,3,4,5,6,7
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
        bitmap_agg(a.user_id) AS order_uv,
        sum(order_create_cnt)  AS order_cnt
    FROM dwm.`dwm_trade_wide_order_create_info_1d`   a 
    WHERE a.dt =  '${date_var}'  AND coalesce(h5_address, '') LIKE  'https://activity.flareflow.tv/index.html#/h5Link/FULL%'
    GROUP BY  1,2,3,4,5,6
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
        coupon_name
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
    FROM  dwd.dwd_trade_bs_order_view           a
    left join dim.dim_user_account_view         b  on  a.user_id = b.user_id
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
        count(*)        AS pay_cnt,
        sum(p.amount)  AS amount
    FROM coupon_id_pay p
    INNER JOIN coupon_name_id   b ON p.coupon_id   = b.id
    INNER JOIN link_coupon_name c ON b.coupon_name = c.coupon_name
    GROUP BY  1,2,3,4,5,6,7
)



,temp as (

SELECT 
    coalesce(a.country_code,b.country_code,c.country_code,d.country_code,'')   country_code,
    coalesce(a.app_language,b.app_language,c.app_language,d.app_language,'')   app_language,
    coalesce(a.platform    ,b.platform    ,c.platform    ,d.platform,'')       platform,
    coalesce(a.user_type   ,b.user_type   ,c.user_type   ,d.user_type,'')      user_type,
    coalesce(a.h5_address  ,b.h5_address  ,c.h5_address  ,d.h5_address,'')     h5_address,
    g.id   ,
    g.link_title   ,
    bitmap_union(a.show_uv)                                                     show_uv ,
    bitmap_union(a.click_uv)                                                    click_uv ,
    max(a.show_pv)                                                              show_pv,
    max(a.click_pv)                                                             click_pv,
    ifnull(bitmap_union_count(a.click_uv) / bitmap_union_count(a.show_uv),0)    click_rate,
    bitmap_union(b.play_uv)                                                     play_uv     ,
    bitmap_union(b.eff_play_uv)                                                 eff_play_uv ,
    max(b.play_time)                                                            play_time   ,
    bitmap_union(b.play_reel)                                                   play_reel   ,
    max(b.episode_cnt)                                                          episode_cnt ,
    bitmap_union(b.finish_uv)                                                   finish_uv ,
    bitmap_union(c.order_uv)                                                    order_uv    ,
    max(c.order_cnt)                                                            order_cnt   ,   
    bitmap_union(d.pay_uv)                                                      pay_uv      ,
    max(d.pay_cnt)                                                              pay_cnt     ,
    max(d.amount)                                                               amount      ,
    ifnull(bitmap_union_count(d.pay_uv) / bitmap_union_count(a.show_uv),0)      pay_rate,
    ifnull(max(d.amount)/bitmap_union_count(a.click_uv),0)                      click_arpu,
    ifnull(max(d.amount)/bitmap_union_count(a.show_uv),0)                       show_arpu,
    ifnull(max(d.amount)/bitmap_union_count(d.pay_uv),0)                        pay_arpu
FROM bf_act_show a
FULL JOIN reel_play   b ON a.dt = b.dt AND a.h5_address = b.h5_address    AND a.country_code=b.country_code AND a.app_language=b.app_language AND a.platform=b.platform AND a.user_type=b.user_type
FULL JOIN order_create c ON a.dt = c.dt AND a.h5_address = c.h5_address    AND a.country_code=c.country_code AND a.app_language=c.app_language AND a.platform=c.platform  AND a.user_type=c.user_type
FULL JOIN pay_success d ON a.dt = d.dt AND a.h5_address = d.h5_address   AND a.country_code=d.country_code AND a.app_language=d.app_language AND a.platform=d.platform AND a.user_type=d.user_type
LEFT JOIN dim.dim_mg_link_generation_view g ON coalesce(a.h5_address  ,b.h5_address  ,c.h5_address  ,d.h5_address,'') = g.link_address   
group by 1,2,3,4,5,6,7
)

select 
'${date_var}' dt,
md5(concat_ws('-',country_code,app_language,platform,user_type,h5_address)) md5_key,
*
from temp