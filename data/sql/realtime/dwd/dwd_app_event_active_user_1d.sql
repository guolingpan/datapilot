SET enable_spill = true;

-- drop table dwd.`dwd_app_event_active_user_1d`;
-- CREATE TABLE dwd.`dwd_app_event_active_user_1d` (
--   `dt` date NOT NULL COMMENT "日期",
--   `event_id` varchar(65533) NOT NULL COMMENT "事件id",
--   `event_name` varchar(65533) NOT NULL COMMENT "事件名称",
--   `event_extra` varchar(65533) NULL COMMENT "扩展属性",
--   `event_time` datetime NULL COMMENT "客户端事件时间",
--   `uid` bigint(20) NULL COMMENT "用户user_id",
--   `campaign_id` varchar(65533) NULL COMMENT "",
--   `ad_match_id` bigint   NULL COMMENT "",
--   `system_name` varchar(65533) NULL COMMENT "系统名称",
--   `language` varchar(65533) NULL COMMENT "语言",
--   `os_version` varchar(65533) NULL COMMENT "操作系统版本",
--   `device_id` varchar(65533) NULL COMMENT "设备id",
--   `app_version` varchar(65533) NULL COMMENT "app版本",
--   `app_language` varchar(65533) NULL COMMENT "app语言",
--   `ip_address` varchar(65533) NULL COMMENT "ip地址",
--   `country_code` varchar(65533) NULL COMMENT "国家",
--   `model` varchar(65533) NULL COMMENT "model",
--   `server_time` datetime NULL COMMENT "服务器接收时间",
--   `localtime` datetime NULL COMMENT "localtime",
--   `checktime` datetime NULL COMMENT "checktime",
--   `session_id` varchar(65533) NULL COMMENT "session_id"
-- ) ENGINE=OLAP
-- PRIMARY KEY(`dt`,`event_id`, `event_name`)
-- PARTITION BY date_trunc('day', dt)
-- DISTRIBUTED BY HASH(dt, event_id);





insert overwrite dwd.`dwd_app_event_active_user_1d`
 partition(dt='${date_var}')
select
a.`day` dt
,a.`event_id`
,a.`event_name`
,a.`event_extra`
,a.`event_time`
,a.`uid`
,COALESCE(d.campaign_id,c.campaign_id)   `campaign_id`
,COALESCE(d.id,c.id)   `ad_match_id`
,a.`system_name`
,a.`language`
,a.`os_version`
,a.`device_id`
,a.`app_version`
,a.`app_language`
,a.`ip_address`
,a.`country_code`
,a.`model`
,a.`server_time`
,a.`localtime`
,a.`checktime`
,a.`session_id`
from (
    select
    *
    from src.src_app_event_all
    where  event_name IN ('active_user', 'app_launch', 'app_start','interactive','interactive_by_push') and `day` = to_date('${date_var}')
)  a
left join ods.ods_bs_user b  on a.uid = b.user_id
left join  (
    select
        id,
        user_id,
        campaign_id,
        short_play_id
    from
    (
        select
        *,
        row_number() over(partition by user_id order by id desc )  ro
        from ods.ods_bs_ad_match
        where
        -- is_merge = 2 and
        is_match = 1
    )  t  where ro = 1
) c  on b.user_id = c.user_id
left join (

    select
        id,
        user_id,
        campaign_id,
        short_play_id
    from
    (
            select
            *,
            row_number() over(partition by user_id,short_play_id  order by create_time desc ) ro
            from ods.ods_bs_ad_match
            where to_date(create_time) > to_date('${date_var}' - interval 7 day)
            -- and is_merge=2
            and is_match=1
            and is_valid_report_v3 =1
    ) t  where ro = 1

) d on c.user_id = d.user_id and c.short_play_id = d.short_play_id;




-- insert overwrite dwd.`dwd_app_event_active_user_1d`  partition(dt='${date_var}')
-- select
--  `day` dt
-- ,`event_id`
-- ,`event_name`
-- ,`event_extra`
-- ,`event_time`
-- ,`uid`
-- ,`campaign_id`
-- ,`id`  ad_match_id
-- ,`system_name`
-- ,`language`
-- ,`os_version`
-- ,`device_id`
-- ,`app_version`
-- ,`app_language`
-- ,`ip_address`
-- ,`country_code`
-- ,`model`
-- ,`server_time`
-- ,`localtime`
-- ,`checktime`
-- ,`session_id`
-- from
-- (

--     select
--         a.*
--         ,ifnull(c.`campaign_id`,'') campaign_id
--         ,ifnull(c.`id`,0) id
--     from (
--         select
--         *
--         from src.src_app_event_all
--         where  `day` = to_date('${date_var}') and  event_name IN ('active_user', 'app_launch', 'app_start','interactive','interactive_by_push')
--     )  a
--     left join (
--         select
--         id,
--         if(user_id is null or trim(user_id) = '','0',trim(user_id))  user_id
--         from  ods.ods_bs_user
--     ) b  on a.uid = b.user_id
--     left join  (

--      select *
--      from
--        (
--         select
--             *,
--             lag(create_time,1,'9000-12-31 00:00:00') over(partition by uid order by create_time) next_create_time
--         from ods.ods_bs_ad_match
--         where  is_valid_report_v3 = 1
--        ) t
--     ) c  on b.id = c.user_id and a.server_time >= c.create_time and a.server_time <c.next_create_time
-- ) t




-- insert overwrite dwd.`dwd_app_event_active_user_1d`  partition(dt='${date_var}')

-- select
--     `day` dt
--     ,`event_id`
--     ,`event_name`
--     ,`event_extra`
--     ,`event_time`
--     ,`uid`
--     ,`campaign_id`
--     ,`id`  ad_match_id
--     ,`system_name`
--     ,`language`
--     ,`os_version`
--     ,`device_id`
--     ,`app_version`
--     ,`app_language`
--     ,`ip_address`
--     ,`country_code`
--     ,`model`
--     ,`server_time`
--     ,`localtime`
--     ,`checktime`
--     ,`session_id`
-- from
-- (
--     select
--         a.*
--         ,ifnull(c.`campaign_id`,'') campaign_id
--         ,ifnull(c.`id`,0) id
--         ,row_number() over(partition by a.event_id order by c.create_time desc) ro
--     from (
--         select
--         *
--         from src.src_app_event_all
--         where `day` = to_date('${date_var}') and event_name in ('active_user', 'app_launch', 'app_start','interactive','interactive_by_push')
--     )  a
--     left join (
--         select
--         id,
--         if(user_id is null or trim(user_id) = '','0',trim(user_id))  user_id
--         from  ods.ods_bs_user
--     ) b  on a.uid = b.user_id
--     left join  (
--         select
--         *
--         from ods.ods_bs_ad_match
--         where  is_valid_report_v3 = 1
--     ) c  on b.id = c.user_id and a.server_time >= c.create_time
-- ) t
-- where ro = 1