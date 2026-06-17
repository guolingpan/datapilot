/**
CREATE TABLE ads.ads_bi_ad_short_cost_info_1d(
  `md5_key`  string COMMENT 'md5_key',
  `short_play_code` string COMMENT '剧id'
  ,`app_language` varchar(65533) COMMENT '界面语言'
  ,`short_play_name` varchar(65533) COMMENT '剧名'
  ,`short_play_name_alias` varchar(65533) COMMENT '别名'
  ,`short_play_type` string COMMENT '短剧类型 1-自制剧 2-解说剧 3-配音翻译剧 ,4-字幕翻译剧，5-版权剧,6-测试剧，7-AI翻译剧，8-自制翻译剧 '
  ,`language_name` string COMMENT '语言'
  ,`pub_time` string COMMENT '上线时间'
  ,`cost_amt` decimal(20, 6) COMMENT '投放消耗($)'
  ,`viewers_unt` bigint COMMENT '播放人数'
  ,`short_play_one_code` string COMMENT '最多流向剧code'
  ,`viewers_unt_one` bigint COMMENT '最多流向用户数'
  ,`short_play_two_code` string COMMENT '第二流向剧code'
  ,`viewers_unt_two` bigint COMMENT '第二流向用户数'
  ,`short_play_three_code` string COMMENT '第三流向剧code'
  ,`viewers_unt_three` bigint COMMENT '第三流向用户数'
  ,`etl_tm` string  COMMENT "清洗时间"
 )
COMMENT '短剧流转情况分析'
PARTITIONED BY (
  `dt` string COMMENT '事件事件' );
*/

    with user_short_three_info_tmp as (   -- 需要当天播放数据,且播放时长>=5秒
        select
          dt,
          user_id,
          app_language,
          short_play_code  as short_play_code
        from dwm.dwm_watch_user_play_time_real_1d -- 观看主表
        where dt >= date_add('${date_var}', -2) and dt <= '${date_var}'
          and eff_watch_cnt > 0 -- 有效观看
          and scene = 'immersion' -- 沉浸页
        group by dt, user_id, app_language, short_play_code
      ),
      total_short_viewers_tmp as ( -- 当天播放每个剧的有效观看人数
        select
          dt,
          short_play_code,-- 剧code
          app_language,-- app语言
          count(distinct user_id) as total_viewers_unt -- 观看用户数
        from user_short_three_info_tmp a
        group by dt, short_play_code, app_language
      ),
    short_flow_code_tmp_1 as ( --后三天及当天观剧
    select
           p.dt,
           p.user_id,
           p.short_play_code as flow_code
    from dwm.dwm_watch_user_play_time_real_1d p
    where p.dt between date_add('${date_var}', -2) and date_add('${date_var}',2) -- 还需计算历史数据
      and p.eff_watch_cnt > 0 -- 有效观看
      and p.scene = 'immersion' -- 沉浸页
    ),
    short_flow_code_tmp as (
    -- 构建流向关系：用户看过的剧 A ,同一用户看过的剧 B（A不等于B）
    select
    t.dt,
    t.short_play_code,
    t.app_language,
    p.user_id,
    p.flow_code -- 流向剧
    from user_short_three_info_tmp t
    inner join short_flow_code_tmp_1 p
        on p.user_id = t.user_id -- 同一用户
       and p.dt between t.dt and date_add(t.dt, 2) -- 流向短剧的观看日期在基础短剧观看日期的0到2天之内（包含当天）
    where p.flow_code <> t.short_play_code
      ),
    flow_code_user_unt as (  -- 统计流向Top3
      select
        dt,
        short_play_code as short_play_code,
        app_language, -- app语言
        max(case when rn = 1 then flow_code end) as short_play_one_code, -- 最多流向剧code
        max(case when rn = 2 then flow_code end) as short_play_two_code, -- 第二流向剧code
        max(case when rn = 3 then flow_code end) as short_play_three_code, -- 第三流向剧code
        sum(case when rn = 1 then viewers_unt end) as viewers_unt_one, -- 最多流向用户数
        sum(case when rn = 2 then viewers_unt end) as viewers_unt_two, -- 第二流向用户数
        sum(case when rn = 3 then viewers_unt end) as viewers_unt_three -- 第三流向用户数
      from (
        select
          dt,
          short_play_code,
          app_language,
          flow_code, -- 流向code
          count(distinct user_id) as viewers_unt,
          row_number() over (partition by dt, short_play_code, app_language order by count(distinct user_id) desc) as rn
        from short_flow_code_tmp a -- 流向关系表
        group by dt, short_play_code, app_language, flow_code
      ) tt
      where rn <= 3
      group by dt, short_play_code, app_language
    ),
     ad_cost_amt_tmp as (  -- 需要严格限制当天数据
        -- 广告投放消耗
        select
          dt,
          short_play_code,
          app_language,
          sum(cost_amt) as cost_amt
        from dwm.dwm_ad_advert_place_cost_1d
        where dt >= date_add('${date_var}', -2) and dt <= '${date_var}'
        and short_play_id is not null
        group by dt, short_play_code, app_language
      )

    -- 主查询：关联数据并插入目标表
    insert overwrite ads.ads_bi_ad_short_cost_info_1d  partition(dt)
    select
      md5(uuid()) as md5_key,
      a.short_play_code as short_play_code,
      a.app_language,
      b.short_play_name,
      b.short_play_name_alias,
      b.short_play_type,
      cast(b.language_name as string) as language_name,
      b.pub_time,
      a.cost_amt as cost_amt,
      a.viewers_unt,
      a.short_play_one_code,
      a.viewers_unt_one,
      a.short_play_two_code,
      a.viewers_unt_two,
      a.short_play_three_code,
      a.viewers_unt_three,
      a.etl_tm,
      a.dt
    from (
      select
        coalesce(t.short_play_code, t1.short_play_code, t2.short_play_code, '') as short_play_code,
        coalesce(t.app_language, t1.app_language, t2.app_language, '') as app_language,
        coalesce(tt.dt, t.dt, t1.dt, t2.dt) as dt,
        sum(nvl(t2.cost_amt, 0)) as cost_amt,
        sum(nvl(t.total_viewers_unt, 0)) as viewers_unt,
        max(t1.short_play_one_code) as short_play_one_code,
        sum(nvl(t1.viewers_unt_one, 0)) as viewers_unt_one,
        max(t1.short_play_two_code) as short_play_two_code,
        sum(nvl(t1.viewers_unt_two, 0)) as viewers_unt_two,
        max(t1.short_play_three_code) as short_play_three_code,
        sum(nvl(t1.viewers_unt_three, 0)) as viewers_unt_three,
        current_timestamp() as etl_tm
      from
     (
        -- 每天全量剧集+日期组合
        select date_add('${date_var}', -2) as dt, short_play_code from dim.dim_short_play_id_info
        union all
        select date_add('${date_var}', -1) as dt, short_play_code from dim.dim_short_play_id_info
        union all
        select '${date_var}' as dt,short_play_code from dim.dim_short_play_id_info
      ) tt
      -- 关联观看数据
      full join total_short_viewers_tmp t on tt.short_play_code = t.short_play_code and tt.dt = t.dt
      -- 关联流向数据
      full join flow_code_user_unt t1 on tt.short_play_code = t1.short_play_code
      and t.app_language = t1.app_language
      and tt.dt = t1.dt
      -- 关联广告消耗数据
      full join ad_cost_amt_tmp t2 on tt.short_play_code = t2.short_play_code
      and t.app_language = t2.app_language
      and tt.dt = t2.dt
      group by
        coalesce(t.short_play_code, t1.short_play_code, t2.short_play_code, ''),
        coalesce(t.app_language, t1.app_language, t2.app_language, ''),
        coalesce(tt.dt, t.dt, t1.dt, t2.dt)
    ) a
    left join dim.dim_short_play_id_info b on a.short_play_code = b.short_play_code
    where trim(a.short_play_code) <> ''