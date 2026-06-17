insert overwrite ads.ads_bi_user_subscrible_info_1d PARTITION(dt='${date_var}')
with user_info as (

  select
   a.user_id
  ,a.country_code user_country_code
  ,a.platform  user_platform
  ,b.os_version  user_os_version
  ,b.app_language  user_app_language
  ,b.app_version  user_app_version
  ,b.campaign_id
  ,b.campaign_name
  ,b.channel utm_source
  ,b.short_play_code  --归因用户(归因剧code),自然用户(首次解锁剧code)
  ,b.optimizer_group_id cp_optimizer_group_id
  ,b.optimizer cp_optimizer
  ,b.invest cp_invest

  ,case when b.dt = '${date_var}' then '1'
        when b.dt between date_sub('${date_var}',7) and date_sub('${date_var}',1) then '2'
        when b.dt <= date_sub('${date_var}',8) then '3'
        else null end user_type

  ,ifnull(subscrible_type,0) subscrible_type
  ,if(a.dt = '${date_var}',1,0) is_new_v2
  ,if(b.dt       is not null,1,0) is_new_v3
  ,if(b.match_id is not null,1,0) is_campaign
  ,if(f.is_active = 1,1,0) is_active
  ,if(g.is_active = 1,1,0) is_active2
  ,if(h.is_active = 1,1,0) is_active7
  ,if(i.is_active = 1,1,0) is_active30
  ,if(f.is_interactive = 1 ,1,0) is_interactive
  ,if(j.is_order_create = 1,1,0) is_order_create
  ,if(j.is_order_create_fail = 1,1,0) is_order_create_fail
  ,if(j.is_order_create_cancel = 1,1,0) is_order_create_cancel

  from dim.dim_user_account_view a
  left join (
    select dt,user_id,match_id,os_version,app_language,app_version,campaign_id,campaign_name,channel,short_play_code,optimizer_group_id,optimizer,invest
    from ads.ads_wide_user_create_v3_1d
    where dt <= '${date_var}'
    qualify row_number() over( partition by coalesce(user_id,match_id) order by dt desc) = 1
  )  b  on a.user_id =  ifnull(b.user_id,b.match_id)
  left join (
       select
        user_id,
        case max(split(sku_id,'.')[6]) when 'week' then 5
                                       when 'month' then 6
                                       when 'year' then 7
                                       else 0 end subscrible_type
      from dwd.dwd_trade_subscription_user_view
      where to_date(end_time) >= '${date_var}' and to_date(start_time)  <= '${date_var}'
      group by user_id
  ) e on a.user_id = e.user_id
  left join (
    select
      user_id
      ,1 is_active
      ,max(if(event_name in ('interactive','app_start','app_launch'),1,0)) is_interactive
    from dwm.dwm_user_wide_active_1d
    where dt = '${date_var}'
    group by 1
  ) f on a.user_id = f.user_id
  left join (
    select
      distinct
      user_id
      ,1 is_active
    from dwm.dwm_user_wide_active_1d
    where dt = date_add('${date_var}',1)
  ) g on a.user_id = g.user_id
  left join (
    select
      distinct
      user_id
      ,1 is_active
    from dwm.dwm_user_wide_active_1d
    where dt = date_add('${date_var}',7)
  ) h on a.user_id = h.user_id
  left join (
    select
      distinct
      user_id
      ,1 is_active
    from dwm.dwm_user_wide_active_1d
    where dt = date_add('${date_var}',30)
  ) i on a.user_id = i.user_id

   left join (

     select
      user_id
      ,max(if(order_create_cnt      > 1,1,0))   is_order_create
      ,max(if(order_create_fail_cnt > 1,1,0))   is_order_create_fail
      ,max(if(order_create_cancel_cnt > 1,1,0)) is_order_create_cancel
    from dwm.dwm_trade_wide_order_create_info_1d
    where dt = '${date_var}'
    group by 1
  ) j on a.user_id = j.user_id




)




select
    dt
    ,md5(concat_ws(
            '-',
    ifnull(country_code,''),ifnull(platform,0),ifnull(os_version,''),ifnull(app_language,''),ifnull(app_version,''),ifnull(utm_source,''),ifnull(user_type,'0'),ifnull(short_play_code,0),ifnull(campaign_id,''),ifnull(campaign_name,''),ifnull(cp_optimizer_group_id,''),ifnull(cp_optimizer,''),ifnull(cp_invest,''),ifnull(subscrible_type,'')
    )) md5_keys
    ,ifnull(country_code            ,'')               country_code
    ,ifnull(platform                ,0)                platform

    ,ifnull(case platform when 1 then concat('Android ',os_version)
                            when 2 then concat('IOS ',os_version)
                            else 'OTHER '     end,'OTHER') os_version

    ,ifnull(app_language            ,'')               app_language
    ,ifnull(app_version             ,'')               app_version
    ,ifnull(utm_source              ,'')               utm_source
    ,ifnull(user_type               ,'0')              user_type
    ,ifnull(short_play_code         ,0)                short_play_code
    ,ifnull(campaign_id             ,'')               campaign_id
    ,ifnull(campaign_name           ,'')               campaign_name
    ,ifnull(cp_optimizer_group_id   ,'')               cp_optimizer_group_id
    ,ifnull(cp_optimizer            ,'')               cp_optimizer
    ,ifnull(cp_invest               ,'')               cp_invest
    ,ifnull(subscrible_type          ,'')               subscrible_type

    ,bitmap_union(bitmap_keys['activer_unt'])  activer_unt
    ,bitmap_union(bitmap_keys['interactive_unt'])  interactive_unt
    ,bitmap_union(bitmap_keys['new_user_v3_cnt'])  new_user_v3_cnt
    ,sum(decimal_keys['all_subscrible'])  all_subscrible
    ,bitmap_union(bitmap_keys['subscrible_unt'])  subscrible_unt
    ,bitmap_union(bitmap_keys['member_subscrible_unt'])  member_subscrible_unt
    ,bitmap_union(bitmap_keys['member_active_unt'])  member_active_unt
    ,bitmap_union(bitmap_keys['member_interactive_unt'])  member_interactive_unt
    ,bitmap_union(bitmap_keys['new_user_v3_subscrible_unt'])  new_user_v3_subscrible_unt
    ,bitmap_union(bitmap_keys['renewal_subscrible_unt'])  renewal_subscrible_unt
    ,bitmap_union(bitmap_keys['expire_subscrible_unt'])  expire_subscrible_unt
    ,bitmap_union(bitmap_keys['subscrible_interactive_d2_unt'])  subscrible_interactive_d2_unt
    ,bitmap_union(bitmap_keys['subscrible_interactive_d7_unt'])  subscrible_interactive_d7_unt
    ,bitmap_union(bitmap_keys['subscrible_interactive_d30_unt'])  subscrible_interactive_d30_unt
    ,sum(int_keys['subscrible_play_duration'])  subscrible_play_duration
    ,sum(int_keys['subscrible_play_episode_cnt'])  subscrible_play_episode_cnt
    ,sum(int_keys['subscrible_play_short_play_cnt'])  subscrible_play_short_play_cnt

    ,bitmap_union(bitmap_keys['subscrible_thing_show_unt'])  subscrible_thing_show_unt
    ,bitmap_union(bitmap_keys['not_renewal_subscrible_unt'])  not_renewal_subscrible_unt
    ,bitmap_union(bitmap_keys['interactive_not_subscrible_unt'])  interactive_not_subscrible_unt
    ,bitmap_union(bitmap_keys['order_create_unt'])  order_create_unt
    ,bitmap_union(bitmap_keys['order_create_subcrible_unt'])  order_create_subcrible_unt
    ,bitmap_union(bitmap_keys['order_create_subscrible_fail_unt'])  order_create_subscrible_fail_unt
    ,bitmap_union(bitmap_keys['order_create_subscrible_cancel_unt'])  order_create_subscrible_cancel_unt

from (

select
    dt,country_code,platform,os_version,app_language,app_version,utm_source,user_type,short_play_code,campaign_id,campaign_name,cp_optimizer_group_id,cp_optimizer,cp_invest,subscrible_type

    ,map<varchar(20),bitmap>{
        'activer_unt':activer_unt,
        'interactive_unt':interactive_unt,
        'new_user_v3_cnt':new_user_v3_cnt,
        'interactive_not_subscrible_unt':interactive_not_subscrible_unt,

        'order_create_unt':order_create_unt
    }  bitmap_keys
    ,map<varchar(20),int(11)>{} int_keys
    ,map<varchar(20),decimal(20,6)>{} decimal_keys
from  (
    select
        '${date_var}' dt
        ,user_country_code  country_code
        ,user_platform   platform
        ,split(user_os_version,'.')[1]  os_version
        ,user_app_language  app_language
        ,user_app_version app_version
        ,ifnull(utm_source,'') utm_source
        ,user_type
        ,short_play_code
        ,ifnull(campaign_id,0) campaign_id
        ,ifnull(campaign_name,'') campaign_name
        ,cp_optimizer_group_id
        ,cp_optimizer
        ,cp_invest
        ,subscrible_type
        ,bitmap_union(to_bitmap(if(is_active = 1,user_id,null))) activer_unt
        ,bitmap_union(to_bitmap(if(is_interactive = 1,user_id,null))) interactive_unt
        ,bitmap_union(to_bitmap(if(is_new_v3 = 1,user_id,null))) new_user_v3_cnt


        ,bitmap_union(to_bitmap(if(subscrible_type = 0 and is_interactive,user_id,null))) interactive_not_subscrible_unt
        ,bitmap_union(to_bitmap(if(is_order_create = 1,user_id,null))) order_create_unt


    from user_info
        group by 1,2,3,4,5,6,7,8,9,10,11,12,13,14,15
) t1

union all


select
    dt,country_code,platform,os_version,app_language,app_version,utm_source,user_type,short_play_code,campaign_id,campaign_name,cp_optimizer_group_id,cp_optimizer,cp_invest,subscrible_type

    ,map<varchar(20),bitmap>{
        'subscrible_unt':subscrible_unt,
        'member_subscrible_unt':member_subscrible_unt,
        'member_active_unt':member_active_unt,
        'member_interactive_unt':member_interactive_unt,
        'new_user_v3_subscrible_unt':new_user_v3_subscrible_unt,
        'renewal_subscrible_unt':renewal_subscrible_unt,
        'expire_subscrible_unt':expire_subscrible_unt,

        'subscrible_interactive_d2_unt':subscrible_interactive_d2_unt,
        'subscrible_interactive_d7_unt':subscrible_interactive_d7_unt,
        'subscrible_interactive_d30_unt':subscrible_interactive_d30_unt,
        'subscrible_thing_show_unt':subscrible_thing_show_unt,
        'not_renewal_subscrible_unt':not_renewal_subscrible_unt,
        'order_create_subcrible_unt':order_create_subcrible_unt,
        'order_create_subscrible_fail_unt':order_create_subscrible_fail_unt,
        'order_create_subscrible_cancel_unt':order_create_subscrible_cancel_unt


    }  bitmap_keys
    ,map<varchar(20),int(11)>{
        'subscrible_play_duration':subscrible_play_duration,
        'subscrible_play_episode_cnt':subscrible_play_episode_cnt,
        'subscrible_play_short_play_cnt':subscrible_play_short_play_cnt

        } int_keys
    ,map<varchar(20),decimal(20,6)>{
        'all_subscrible':all_subscrible
    } decimal_keys
from (
   select
   '${date_var}'  dt
   ,a.country_code
   ,a.platform
   ,split(b.user_os_version,'.')[1]  os_version
   ,a.app_language
   ,a.app_version
   ,b.utm_source
   ,b.user_type
   ,a.short_play_code
   ,a.campaign_id
   ,g.campaign_name
   ,b.cp_optimizer_group_id
   ,b.cp_optimizer
   ,b.cp_invest
   ,b.subscrible_type
   ,sum(       if(a.is_book = 1,a.real_dollar,0))          all_subscrible
   ,bitmap_agg(if(a.is_book = 1,a.user_id    ,null))       subscrible_unt
   ,bitmap_agg(if(a.is_member = 1,a.user_id,null))         member_subscrible_unt
   ,bitmap_agg(if(a.is_member = 1 and is_active      = 1,a.user_id,null))      member_active_unt
   ,bitmap_agg(if(a.is_member = 1 and is_interactive = 1,a.user_id,null))      member_interactive_unt
   ,bitmap_agg(if(is_new_v3 = 1 and a.is_book  = 1 ,a.user_id,null))           new_user_v3_subscrible_unt

   ,bitmap_agg(if(a.is_expire = 1 and a.is_book = 1,a.user_id,null))      renewal_subscrible_unt
   ,bitmap_agg(if(a.is_expire = 1,a.user_id,null))      expire_subscrible_unt


   ,bitmap_agg(if(a.is_book = 1 and b.is_active2 = 1,a.user_id,null))      subscrible_interactive_d2_unt
   ,bitmap_agg(if(a.is_book = 1 and b.is_active7 = 1,a.user_id,null))      subscrible_interactive_d7_unt
   ,bitmap_agg(if(a.is_book = 1 and b.is_active30 = 1,a.user_id,null))      subscrible_interactive_d30_unt

   ,max(d.subscrible_play_duration)       subscrible_play_duration
   ,max(d.subscrible_play_episode_cnt)    subscrible_play_episode_cnt
   ,max(d.subscrible_play_short_play_cnt) subscrible_play_short_play_cnt

   ,bitmap_agg(e.user_id)      subscrible_thing_show_unt
   ,bitmap_agg(if(a.is_expire = 1 and a.is_book <> 1,a.user_id,null))      not_renewal_subscrible_unt

   ,bitmap_agg(if(f.is_order_create > 0,a.user_id,null))      order_create_subcrible_unt
   ,bitmap_agg(if(f.is_order_create_fail > 0,a.user_id,null))      order_create_subscrible_fail_unt
   ,bitmap_agg(if(f.is_order_create_cancel > 0,a.user_id,null))      order_create_subscrible_cancel_unt
   from (

     select
     country_code
     ,platform
     ,app_language
     ,app_version
     ,short_play_code
     ,campaign_id
     ,user_id
    ,max(if('${date_var}' between date(start_time) and  date(end_time),1,0)) is_member
    ,max(if(date(end_time) = '${date_var}',1,0))  is_expire
    ,max(if(dt = '${date_var}',1,0))  is_book
    ,sum(if(dt = '${date_var}',real_dollar,0)) real_dollar
    from dwd.dwd_trade_subscription_user_view
    where status in (1,2,5)
    group by 1,2,3,4,5,6,7

   )  a
   left join user_info    b on a.user_id = b.user_id
   left join (
        select
        user_id
        ,sum(watch_times) subscrible_play_duration
        ,count(distinct if(eff_watch_cnt > 0,  concat('-',short_play_code,episode),null))  subscrible_play_episode_cnt
        ,count(distinct if(eff_watch_cnt > 0,  short_play_code,null))                      subscrible_play_short_play_cnt
        from  dwm.dwm_watch_user_play_time_real_1d
        where dt = '${date_var}'
        group by 1
   ) d on a.user_id = d.user_id

   left join (
    select
     distinct  user_id
    from  dwm.dwm_trade_user_subscrible_thing_show_1d
    where dt = '${date_var}'
   ) e on a.user_id = e.user_id

  left join (

     select
      user_id
      ,max(if(order_create_cnt        > 0,1,0))   is_order_create
      ,max(if(order_create_fail_cnt   > 0,1,0))   is_order_create_fail
      ,max(if(order_create_cancel_cnt > 0,1,0)) is_order_create_cancel
    from dwm.dwm_trade_wide_order_create_info_1d
    where dt = '${date_var}'
    group by 1
  ) f on a.user_id = f.user_id

  left join (
   select distinct  campaign_id,campaign_name
   from dim.dim_mg_campaign_info_view
  ) g on a.campaign_id = g.campaign_id
   group by 1,2,3,4,5,6,7,8,9,10,11,12,13,14,15
) t2


) ttt
group by 1,2,3,4,5,6,7,8,9,10,11,12,13,14,15,16
;