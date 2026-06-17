set query_timeout = 900;
SET enable_spill = true;
SET spill_mode = "force" ;



insert overwrite dwm.`dwm_watch_user_initial_loading_time_1d_mid_mod2`  partition(dt='${date_var}',user_id_mod=2)  -- 表达式分区建表才支持 这种写法---
      select    a.dt,
                pmod(a.user_id,4) user_id_mod,
                a.user_id,
                a.event_id,
                a.server_time,
                a.platform,a.os_version,a.sys_language,a.app_language,a.country_code,a.app_version,
                cast(parse_json(event_extra) -> 'reel_id' as int ) as short_play_code,
                cast(parse_json(event_extra) -> 'time' as int ) as time,
                cast(parse_json(event_extra) -> 'play_direction' as string ) as play_direction,
                cast(parse_json(event_extra) -> 'scene' as string ) as scene
      from (

        select a.dt,
            a.platform,
            a.event_name,
            a.user_id,
            a.event_id,
            a.os_version,
            a.sys_language,
            a.country_code,
            a.app_language,
            a.app_version,
            a.event_extra,
            a.server_time --  数据上报时间
      from dwd.dwd_flow_app_event_all_view  a
      where a.dt='${date_var}'
      and a.event_name = 'initial_loading_time'
      and   pmod(user_id,4)=2
            -- 事件id相同的数据保留当天上报的最后一条 数据去重的排序
      qualify row_number()over(partition by a.dt,a.event_id,a.event_name order by a.server_time desc ) =1
      ) a