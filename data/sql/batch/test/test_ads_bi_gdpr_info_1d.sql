insert overwrite table test.test_ads_bi_gdpr_info_1d  partition(dt='${date_var}')
SELECT
       coalesce(a.country_code, b.country_code, '0') as country_code -- 国家代码
     , coalesce(a.platform, b.platform, 0) as platform  -- 手机系统1-安卓2-iOS
     , a.dau as dau -- 活跃用户数
     , b.gdpr_pop_show_unt as gdpr_pop_show_unt  -- 弹窗用户数
     , b.gdpr_action_unt as gdpr_action_unt-- 点击用户数
     , b.gdpr_click_cnt  -- 弹窗次数
     , b.gdpr_action_cnt -- 点击次数
     , current_timestamp() as etl_tm  -- 清洗时间
FROM ( --dau计算
         SELECT
             dt -- 注册时间
              , coalesce(country_code, '') as country_code  -- 国家代码
              , coalesce(platform, 0) as platform -- 手机系统  1-安卓 2-iOS
              , coalesce(app_version, '') as app_version  -- 应用版本
              , bitmap_agg(user_id) as dau  -- 活跃用户
         FROM dwm.dwm_user_wide_active_1d
         WHERE dt = '${date_var}'
           AND version_compare(coalesce(app_version, ''), '1.2.8') >= 0
         GROUP BY dt, coalesce(country_code, ''), coalesce(platform, 0), coalesce(app_version, '')
     ) a
         FULL JOIN (
    SELECT
        dt -- 注册日期
         , coalesce(country_code, '') as country_code  -- 国家代码
         , coalesce(platform, 0) as platform   -- 手机系统
         , coalesce(app_version, '') as app_version -- 应用版本
         , bitmap_agg(if(event_name = 'gdpr_pop_show', user_id, null)) as gdpr_pop_show_unt  -- 弹窗用户数
         , bitmap_agg(if(event_name = 'gdpr_select', user_id, null)) as gdpr_action_unt -- 点击用户数
         , sum(if(event_name = 'gdpr_pop_show', show_cnt, 0)) as gdpr_click_cnt  -- 弹窗次数
         , sum(if(event_name = 'gdpr_select', show_cnt, 0)) as gdpr_action_cnt  -- 点击次数
    FROM (
             SELECT
                 dt
                  , country_code
                  , event_name
                  , platform
                  , user_id
                  , show_cnt
                  , app_version
             FROM dwm.dwm_flow_user_gdpr_message_1d
             WHERE dt = '${date_var}'
               AND event_name IN ('gdpr_pop_show', 'gdpr_select')
               AND version_compare(coalesce(app_version, ''), '1.2.8') >= 0
         ) t1
    GROUP BY dt, coalesce(country_code, ''), coalesce(platform, 0), coalesce(app_version, '')
) b
                   ON a.dt = b.dt
                       AND a.platform = b.platform
                       AND a.country_code = b.country_code
                       AND a.app_version = b.app_version
;