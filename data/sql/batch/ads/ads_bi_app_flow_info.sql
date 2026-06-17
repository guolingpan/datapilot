insert overwrite ads.ads_bi_app_flow_info partition(dt='${date_var}')
with active as (
    select dt,nvl(country_code,'') as country_code,nvl(app_language,'') as app_language,nvl(platform,'') platform,
           bitmap_agg(user_id) as dau
    from dwm.dwm_user_wide_active_1d
    where dt='${date_var}' and event_name in('app_start','app_launch','interactive')
    group by 1,2,3,4
),other as (
    select dt, nvl(country_code,'') as country_code,nvl(app_language,'') as app_language,nvl(platform,'') platform,
           bitmap_agg(if(event_name='reel_show' and scene='shorts',user_id,null)) as short_unt, -- 首页uv
           bitmap_agg(if(event_name='discover_show_success',user_id,null)) as home_page_unt, -- 首页uv
           bitmap_agg(if(event_name='mylist_show',user_id,null)) as mylist_show_unt,   -- mylist_uv
           bitmap_agg(if(event_name='me_show',user_id,null)) as me_show_unt,           -- 我的页面展示uv
           bitmap_agg(if(event_name='search_page_show',user_id,null)) as  home_page_search_unt,-- 首页搜索uv
           bitmap_agg(if(event_name='subscribe_show' and page_from='shorts',user_id,null)) as  short_subcribe_unt, -- short_订阅详情uv
           bitmap_agg(if(event_name='like_click' and scene='shorts',user_id,null)) as  short_like_click_unt, -- short_点赞uv
           bitmap_agg(if(event_name='login_windows_show' and page_from='login_page',user_id,null)) as  my_login_unt, -- 我的-login_uv
           bitmap_agg(if(event_name='subscribe_show' and page_from='mine',user_id,null)) as  my_subscribe_unt, -- 我的-订阅uv
           bitmap_agg(if(event_name='recharge_show' and scene='recharge,recharge_subscribe',user_id,null)) as  my_topup_unt, -- 我的-topup_uv
           bitmap_agg(if(event_name='reward_show',user_id,null)) as  rs_unt, -- 任务中心uv
           bitmap_agg(if(event_name='reward_show' and scene='discover',user_id,null)) as  rs_discover_unt, -- 任务中心_首页uv
           bitmap_agg(if(event_name='reward_show' and scene='profile_reward',user_id,null)) as  rs_my_payge_unt, -- 任务中心_我的页面uv
           bitmap_agg(if(event_name='reward_show' and scene='push',user_id,null)) as  rs_push_unt, -- 任务中心_点击推送uv
           bitmap_agg(if(event_name='reward_show' and scene='binding',user_id,null)) as  rs_bind_unt, -- 任务中心_绑定成功uv
           bitmap_agg(if(event_name='reward_show' and scene='shorts',user_id,null)) as  rs_feed_unt, -- 任务中心_feed流uv
           bitmap_agg(if(event_name='reward_show' and scene='ads_coins',user_id,null)) as  rs_ads_coins_unt, -- 任务中心_剧集解锁-沉浸页待解锁弹窗uv
           bitmap_agg(if(event_name='reward_show' and scene='unlock_button_popup',user_id,null)) as  rs_unlock_button_popup_unt, -- 任务中心_待解锁页面uv
           bitmap_agg(if(event_name='reward_show' and scene='immersion_reward',user_id,null)) as  rs_immersion_reward_unt -- 任务中心_沉浸页右上角uv
    from(
        select dt,event_name,country_code,app_language,platform,user_id,
               get_json_object(a.event_extra,'$.from') as  page_from,
               get_json_object(a.event_extra,'$.scene') as scene,
               row_number() over(partition by dt,event_id,event_name order by server_time desc,sort_field) as rn
        from dwd.dwd_flow_app_event_all_user  a
        where dt='${date_var}'
          and event_name in('reel_show','discover_show_success','mylist_show','me_show','search_page_show','subscribe_show','like_click',
                            'login_windows_show','recharge_show','reward_show'
        ) and u_device_id is not null
    )ev
    where rn=1
    group by 1,2,3,4
)
select md5(concat_ws('_',dt,country_code,app_language,platform)) as md5_key,
       country_code,
       app_language,
       platform,
       dau,
       short_unt,
       home_page_unt,
       mylist_show_unt,
       me_show_unt,
       home_page_search_unt,
       short_subcribe_unt,
       short_like_click_unt,
       my_login_unt,
       my_subscribe_unt,
       my_topup_unt,
       rs_unt,
       rs_discover_unt,
       rs_my_payge_unt,
       rs_push_unt,
       rs_bind_unt,
       rs_feed_unt,
       rs_ads_coins_unt,
       rs_unlock_button_popup_unt,
       rs_immersion_reward_unt,
       current_timestamp() as etl_tm
from(
    select coalesce(a.dt,c.dt) as dt,
           coalesce(a.country_code,c.country_code) as country_code,
           coalesce(a.app_language,c.app_language) as app_language,
           cast(coalesce(a.platform,c.platform) as int) as platform,
           bitmap_union(a.dau) as dau,
           bitmap_union(c.short_unt) as short_unt,
           bitmap_union(c.home_page_unt) as home_page_unt,
           bitmap_union(c.mylist_show_unt) as mylist_show_unt,
           bitmap_union(c.me_show_unt) as me_show_unt,
           bitmap_union(c.home_page_search_unt) as home_page_search_unt,
           bitmap_union(c.short_subcribe_unt) as short_subcribe_unt,
           bitmap_union(c.short_like_click_unt) as short_like_click_unt,
           bitmap_union(c.my_login_unt) as my_login_unt,
           bitmap_union(c.my_subscribe_unt) as my_subscribe_unt,
           bitmap_union(c.my_topup_unt) as my_topup_unt,
           bitmap_union(c.rs_unt) as rs_unt,
           bitmap_union(c.rs_discover_unt) as rs_discover_unt,
           bitmap_union(c.rs_my_payge_unt) as rs_my_payge_unt,
           bitmap_union(c.rs_push_unt) as rs_push_unt,
           bitmap_union(c.rs_bind_unt) as rs_bind_unt,
           bitmap_union(c.rs_feed_unt) as rs_feed_unt,
           bitmap_union(c.rs_ads_coins_unt) as rs_ads_coins_unt,
           bitmap_union(c.rs_unlock_button_popup_unt) as rs_unlock_button_popup_unt,
           bitmap_union(c.rs_immersion_reward_unt) as rs_immersion_reward_unt
    from active a
    full join other c on a.dt=c.dt and a.country_code=c.country_code and a.app_language=c.app_language and a.platform=c.platform
    group by 1,2,3,4
)t1;