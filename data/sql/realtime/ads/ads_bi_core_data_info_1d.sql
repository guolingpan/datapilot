

SET enable_spill = true;
SET spill_mode =    "auto" ;
set query_timeout = 900;

insert overwrite ads.ads_bi_core_data_info_1d partition(dt = '${date_var}')

with user_info as (

  select
   a.user_id
  ,a.country_code    user_country_code
  ,a.platform        user_platform
  ,b.os_version      user_os_version
  ,b.app_language    user_app_language
  ,b.app_version     user_app_version
  ,b.campaign_id
  ,b.campaign_name
  ,b.channel         utm_source

  ,b.short_play_code     --归因用户(归因剧code),自然用户(首次解锁剧code)
  ,b.optimizer_group_id  cp_optimizer_group_id
  ,b.optimizer           cp_optimizer
  ,b.invest              cp_invest

  ,case when b.dt = '${date_var}' then '1'
        when b.dt between date_sub('${date_var}',7) and date_sub('${date_var}',1) then '2'
        when b.dt <= date_sub('${date_var}',8) then '3'
        else null end user_type

  ,subscrible_type
  ,if(a.dt = '${date_var}',1,0) is_new_v2
  ,if(b.dt = '${date_var}',1,0) is_new_v3
  ,if(b.dt = '${date_var}' and b.match_id is not null,1,0) is_campaign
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
  ) c on a.user_id = c.user_id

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



,bitmap_union(bitmap_keys['new_user_v3_cnt'])  new_user_v3_cnt
,bitmap_union(bitmap_keys['new_user_campaign_v3_cnt'])  new_user_campaign_v3_cnt
,bitmap_union(bitmap_keys['new_user_v2_cnt'])  new_user_v2_cnt
,bitmap_union(bitmap_keys['new_user_natural_v3_cnt'])  new_user_natural_v3_cnt
,bitmap_union(bitmap_keys['dau_user_cnt'])  dau_cnt
,bitmap_union(bitmap_keys['login_user_cnt'])  login_user_cnt
,bitmap_union(bitmap_keys['parse_to_jump_user_cnt'])   parse_to_jump_user_cnt
,bitmap_union(bitmap_keys['start_to_parse_user_cnt'])  start_to_parse_user_cnt
,bitmap_union(bitmap_keys['immersion_user_cnt'])  immersion_user_cnt
,max(int_keys['valid_episode_cnt'])  valid_episode_cnt
,ifnull(max(decimal_keys['all_pay']),0)  +  ifnull(max(decimal_keys['all_subscrible']),0)  +   ifnull(max(decimal_keys['all_ad_income']),0) all_income
,ifnull(max(decimal_keys['all_pay']),0)  +  ifnull(max(decimal_keys['all_subscrible']),0)  +   ifnull(max(decimal_keys['all_ad_income_fix']),0) all_income_fix
,ifnull(max(decimal_keys['pure_all_pay']),0)  +  ifnull(max(decimal_keys['pure_all_subscrible']),0)  +   ifnull(max(decimal_keys['all_ad_income_fix']),0) pure_all_income
-- ,ifnull(max(decimal_keys['all_pay']),0)  +  ifnull(max(decimal_keys['all_subscrible']),0)  +   ifnull(max(decimal_keys['all_ad_income']),0) - ifnull(max(decimal_keys['all_return_subscrible']),0)  return_all_income
,ifnull(max(decimal_keys['all_pay']),0)  +  ifnull(max(decimal_keys['all_subscrible']),0)  +   ifnull(max(decimal_keys['all_ad_income_fix']),0)  return_all_income

,ifnull(max(decimal_keys['all_cost']),0) all_cost
,ifnull(max(decimal_keys['pure_all_cost']),0) pure_all_cost
,ifnull(max(decimal_keys['new_user_all_pay']),0) + ifnull(max(decimal_keys['new_user_all_subscrible']),0) + ifnull(max(decimal_keys['new_user_all_ad_income']),0) new_user_all_income
,ifnull(max(decimal_keys['new_user_all_pay']),0) + ifnull(max(decimal_keys['new_user_all_subscrible']),0) + ifnull(max(decimal_keys['new_user_all_ad_income_fix']),0) new_user_all_income_fix



,ifnull(max(decimal_keys['new_user_all_pay']),0)        new_user_all_pay
,ifnull(max(decimal_keys['new_user_all_subscrible']),0)  new_user_all_subscrible
,ifnull(max(decimal_keys['new_user_all_ad_income']),0)  new_user_all_ad_income
,ifnull(max(decimal_keys['new_user_all_ad_income_fix']),0)  new_user_all_ad_income_fix


,ifnull(max(decimal_keys['pure_new_user_all_pay']),0) + ifnull(max(decimal_keys['pure_new_user_all_subscrible']),0) + ifnull(max(decimal_keys['new_user_all_ad_income']),0) pure_new_user_all_income
,ifnull(max(decimal_keys['pure_new_user_all_pay']),0) + ifnull(max(decimal_keys['pure_new_user_all_subscrible']),0) + ifnull(max(decimal_keys['new_user_all_ad_income_fix']),0) pure_new_user_all_income_fix
,ifnull(max(decimal_keys['new_user_all_cost']),0)  new_user_all_cost
,ifnull(max(decimal_keys['pure_new_user_all_cost']),0)  pure_new_user_all_cost
,ifnull(max(decimal_keys['all_pay']),0)  all_pay
,bitmap_union(bitmap_keys['pay_user_cnt'])  pay_user_cnt
,ifnull(max(decimal_keys['all_subscrible']),0)  all_subscrible
,bitmap_union(bitmap_keys['subscrible_user_cnt'])  subscrible_user_cnt
,ifnull(max(decimal_keys['all_ad_income']),0)  all_ad_income
,ifnull(max(decimal_keys['all_ad_income_fix']),0)  all_ad_income_fix
,bitmap_union(bitmap_keys['charge_user_cnt'])  charge_user_cnt
,bitmap_union(bitmap_keys['new_charge_user_cnt'])  new_charge_user_cnt

,bitmap_union(bitmap_keys['return_subscrible_user_cnt'])  return_subscrible_user_cnt
,ifnull(max(decimal_keys['all_return_subscrible']),0)  all_return_subscrible

,bitmap_union(bitmap_keys['return_pay_user_cnt'])  return_pay_user_cnt
,ifnull(max(decimal_keys['all_return_pay']),0)  all_return_pay

,bitmap_union( bitmap_or( ifnull(bitmap_keys['return_subscrible_user_cnt'] ,bitmap_empty()), ifnull(bitmap_keys['return_pay_user_cnt'] ,bitmap_empty())))  all_return_user_cnt

,ifnull(max(decimal_keys['all_return_subscrible']),0) + ifnull(max(decimal_keys['all_return_pay']),0) all_return_income


,bitmap_union(bitmap_keys['launch_user_cnt'])  launch_user_cnt
,bitmap_union(bitmap_keys['order_create_user_cnt'])  order_create_user_cnt
,bitmap_union(bitmap_keys['order_create_fail_user_cnt'])  order_create_fail_user_cnt
,bitmap_union(bitmap_keys['order_create_cancel_user_cnt'])  order_create_cancel_user_cnt
,max(int_keys['all_session_cnt'])  all_session_cnt
,max(int_keys['all_session_duration'])  all_session_duration
,bitmap_union(bitmap_keys['all_session_user_cnt'])  all_session_user_cnt
,max(int_keys['push_cnt'])  push_cnt
,bitmap_union(bitmap_keys['push_user_cnt'])  push_user_cnt
,max(int_keys['push_click_cnt'])  push_click_cnt
,bitmap_union(bitmap_keys['push_click_user_cnt'])  push_click_user_cnt

,max(int_keys['ad_impression_cnt'])  ad_impression_cnt
,max(int_keys['ad_impression_reward_cnt'])  ad_impression_reward_cnt
,max(int_keys['ad_impression_interstitial_cnt'])  ad_impression_interstitial_cnt
,max(int_keys['ad_impression_appopen_cnt'])  ad_impression_appopen_cnt
,max(int_keys['ad_impression_native_cnt'])  ad_impression_native_cnt
,bitmap_union(bitmap_keys['ad_impression_user_cnt'])  ad_impression_user_cnt

,max(int_keys['ad_show_cnt'])  ad_show_cnt
,max(int_keys['ad_show_reward_cnt'])  ad_show_reward_cnt
,max(int_keys['ad_show_interstitial_cnt'])  ad_show_interstitial_cnt
,max(int_keys['ad_show_appopen_cnt'])  ad_show_appopen_cnt
,max(int_keys['ad_show_native_cnt'])  ad_show_native_cnt
,bitmap_union(bitmap_keys['ad_show_user_cnt'])  ad_show_user_cnt


from
(


select
    dt,country_code,platform,os_version,app_language,app_version,utm_source,user_type,short_play_code,campaign_id,campaign_name,cp_optimizer_group_id,cp_optimizer,cp_invest,subscrible_type

    ,map<varchar(20),bitmap>{
        'new_user_v3_cnt':new_user_v3_cnt,
        'new_user_campaign_v3_cnt':new_user_campaign_v3_cnt,
        'new_user_v2_cnt':new_user_v2_cnt,
        'new_user_natural_v3_cnt':new_user_natural_v3_cnt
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
        ,bitmap_union(to_bitmap(if(is_new_v3 = 1,user_id,null))) new_user_v3_cnt
        ,bitmap_union(to_bitmap(if(is_campaign = 1,user_id,null))) new_user_campaign_v3_cnt
        ,bitmap_union(to_bitmap(if(is_new_v2 = 1,user_id,null))) new_user_v2_cnt
        ,bitmap_union(to_bitmap(if(is_new_v2 = 1 and is_campaign <> 1 ,user_id,null))) new_user_natural_v3_cnt
    from user_info
        group by 1,2,3,4,5,6,7,8,9,10,11,12,13,14,15
) tt




union all




select
    dt,country_code,platform,os_version,app_language,app_version,utm_source,user_type,short_play_code,campaign_id,campaign_name,cp_optimizer_group_id,cp_optimizer,cp_invest,subscrible_type
    ,map<varchar(20),bitmap>{
        'dau_user_cnt':dau_user_cnt,
        'login_user_cnt':login_user_cnt,
        'launch_user_cnt':launch_user_cnt
    }  bitmap_keys
    ,map<varchar(20),int(11)>{} int_keys
    ,map<varchar(20),decimal(20,6)>{} decimal_keys
from
(

    select
    a.dt
    ,a.country_code
    ,a.platform
    ,split(a.os_version,'.')[1] os_version
    ,a.app_language
    ,a.app_version
    ,ifnull(b.utm_source,'') utm_source
    ,b.user_type
    ,b.short_play_code
    ,ifnull(b.campaign_id,0) campaign_id
    ,ifnull(b.campaign_name,'') campaign_name
    ,b.cp_optimizer_group_id
    ,b.cp_optimizer
    ,b.cp_invest
    ,subscrible_type
    ,bitmap_agg(a.user_id) dau_user_cnt
    ,bitmap_agg(if(event_name in  ('interactive','app_start','app_launch'),a.user_id,null)) login_user_cnt
    ,bitmap_agg(if(event_name in  ('interactive','app_start','app_launch'),a.user_id,null)) launch_user_cnt

    from dwm.dwm_user_wide_active_1d  a
    left join user_info b on a.user_id = b.user_id
    where a.dt = '${date_var}'
    group by 1,2,3,4,5,6,7,8,9,10,11,12,13,14,15

) t1



union all

select
    dt,country_code,platform,os_version,app_language,app_version,utm_source,user_type,short_play_code,campaign_id,campaign_name,cp_optimizer_group_id,cp_optimizer,cp_invest,subscrible_type
    ,map<varchar(20),bitmap>{
        'start_to_parse_user_cnt':start_to_parse_user_cnt,
        'parse_to_jump_user_cnt':parse_to_jump_user_cnt
    }  bitmap_keys
    ,map<varchar(20),int(11)>{} int_keys
    ,map<varchar(20),decimal(20,6)>{} decimal_keys
from  (
    select
    dt
    ,country_code
    ,platform
    ,split(os_version,'.')[1] os_version
    ,app_language
    ,app_version
    ,ifnull(c.utm_source,'') utm_source
    ,c.user_type
    ,c.short_play_code
    ,ifnull(c.campaign_id,0) campaign_id
    ,ifnull(c.campaign_name,'') campaign_name
    ,c.cp_optimizer_group_id
    ,c.cp_optimizer
    ,c.cp_invest
    ,subscrible_type
    ,bitmap_agg(a.user_id) start_to_parse_user_cnt
    ,bitmap_agg(b.user_id) parse_to_jump_user_cnt

    from dwm.dwm_ad_start_to_parse_1d a
    left join (
       select distinct user_id
       from  dwm.dwm_ad_parse_to_jump_1d
       where dt =  '${date_var}'
    ) b on  a.user_id = b.user_id
    left join user_info c on a.user_id = c.user_id
    where a.dt =  '${date_var}' and a.short_play_code > 0
    group by 1,2,3,4,5,6,7,8,9,10,11,12,13,14,15
) t3





union all

select
    dt,country_code,platform,os_version,app_language,app_version,utm_source,user_type,short_play_code,campaign_id,campaign_name,cp_optimizer_group_id,cp_optimizer,cp_invest,subscrible_type
    ,map<varchar(20),bitmap>{'watch_user_cnt':watch_user_cnt  }  bitmap_keys
    ,map<varchar(20),int(11)>{'valid_episode_cnt':valid_episode_cnt} int_keys
    ,map<varchar(20),decimal(20,6)>{} decimal_keys
from (
    select
        dt
        ,country_code
        ,platform
        ,split(os_version,'.')[1] os_version
        ,app_language
        ,app_version
        ,ifnull(b.utm_source,'') utm_source
        ,b.user_type
        ,b.short_play_code
        ,ifnull(b.campaign_id,0) campaign_id
        ,ifnull(b.campaign_name,'') campaign_name
        ,b.cp_optimizer_group_id
        ,b.cp_optimizer
        ,b.cp_invest
        ,subscrible_type
        ,bitmap_agg(a.user_id) watch_user_cnt
        ,count(distinct concat_ws('-',a.user_id,a.short_play_code,a.episode))  valid_episode_cnt
    from  dwm.dwm_watch_user_play_time_real_1d a
    left join user_info b on a.user_id = b.user_id
    where  dt =  '${date_var}' and eff_watch_cnt > 0
    group by 1,2,3,4,5,6,7,8,9,10,11,12,13,14,15
) t4



union all

select
    dt,country_code,platform,os_version,app_language,app_version,utm_source,user_type,short_play_code,campaign_id,campaign_name,cp_optimizer_group_id,cp_optimizer,cp_invest,subscrible_type
    ,map<varchar(20),bitmap>{'immersion_user_cnt':immersion_user_cnt}  bitmap_keys
    ,map<varchar(20),int(11)>{} int_keys
    ,map<varchar(20),decimal(20,6)>{} decimal_keys
from (
    select
        dt
        ,country_code
        ,platform
        ,split(os_version,'.')[1] os_version
        ,app_language
        ,app_version
        ,ifnull(b.utm_source,'') utm_source
        ,b.user_type
        ,b.short_play_code
        ,ifnull(b.campaign_id,0) campaign_id
        ,ifnull(b.campaign_name,'') campaign_name
        ,b.cp_optimizer_group_id
        ,b.cp_optimizer
        ,b.cp_invest
        ,subscrible_type
        ,bitmap_agg(if(scene = 'immersion',a.user_id,null)) immersion_user_cnt
    from  dwm.dwm_watch_user_reel_play_1d a
    left join user_info b on a.user_id = b.user_id
    where  dt =  '${date_var}'
    group by 1,2,3,4,5,6,7,8,9,10,11,12,13,14,15
) t5




union all

select
    dt,country_code,platform,os_version,app_language,app_version,utm_source,user_type,short_play_code,campaign_id,campaign_name,cp_optimizer_group_id,cp_optimizer,cp_invest,subscrible_type
    ,map<varchar(20),bitmap>{'cost_user_cnt':bitmap_empty()}  bitmap_keys
    ,map<varchar(20),int(11)>{} int_keys
    ,map<varchar(20),decimal(20,6)>
        {
        'all_cost':all_cost,
        'new_user_all_cost':new_user_all_cost,
        'pure_all_cost':pure_all_cost,
        'pure_new_user_all_cost':pure_new_user_all_cost
        } decimal_keys

from (
      select
       a.dt
       ,country_code
       -- ,if(platform in (-1,1),1,2) platform
       ,case when platform in(-1,1) then 1
            when platform in(-2,2) then 2
            when platform is null then 0
            else platform
            end as platform
       ,c.user_os_version os_version
       ,a.app_language
       ,c.user_app_version  app_version
       ,channel utm_source
       ,c.user_type
       ,a.short_play_code

       ,a.campaign_id
       ,a.campaign_name
       ,optimizer_group_id cp_optimizer_group_id
       ,optimizer  cp_optimizer
       ,invest  cp_invest
       ,c.subscrible_type
       ,sum(if(user_cnt > 0,cost_amt/user_cnt,cost_amt))  all_cost
       ,sum(if(c.is_new_v3=1,if(user_cnt > 0,cost_amt/user_cnt,cost_amt),0))        new_user_all_cost
       ,sum(if(user_cnt > 0,cost_net_amt/user_cnt,cost_net_amt))                        pure_all_cost
       ,sum(if(c.is_new_v3=1,if(user_cnt > 0,cost_net_amt/user_cnt,cost_net_amt),0))    pure_new_user_all_cost
      from  dwm.dwm_ad_advert_place_cost_1d a
      left  join (
        select campaign_id,user_id
        from  dwd.dwd_ad_bs_ad_match_view
        where dt =  '${date_var}'
        group by 1,2
      ) b on  a.campaign_id = b.campaign_id
      left join user_info c on b.user_id = c.user_id and c.is_campaign = 1
      left join (
        select campaign_id,count(distinct user_id) user_cnt
        from  dwd.dwd_ad_bs_ad_match_view
        where dt =  '${date_var}'
        group by 1
      ) d on  a.campaign_id = d.campaign_id
      where  a.dt =  '${date_var}'
      group by 1,2,3,4,5,6,7,8,9,10,11,12,13,14,15
) t6




union all

select

dt,country_code,platform,os_version,app_language,app_version,utm_source,user_type,short_play_code,campaign_id,campaign_name,cp_optimizer_group_id,cp_optimizer,cp_invest,subscrible_type
,map<varchar(20),bitmap>
    {
    'pay_user_cnt':pay_user_cnt,
    'subscrible_user_cnt':subscrible_user_cnt,
    'charge_user_cnt':charge_user_cnt,
    'new_charge_user_cnt':new_charge_user_cnt,
    'return_pay_user_cnt':return_pay_user_cnt,
    'return_subscrible_user_cnt':return_subscrible_user_cnt
    }  bitmap_keys
,map<varchar(20),int(11)>{} int_keys
,map<varchar(20),decimal(20,6)>
    {
    'all_return_pay':all_return_pay,
    'all_pay':all_pay,
    'all_return_subscrible':all_return_subscrible,
    'all_subscrible':all_subscrible,
    'pure_all_pay':pure_all_pay,
    'pure_all_subscrible':pure_all_subscrible,
    'new_user_all_pay':new_user_all_pay,
    'new_user_all_subscrible':new_user_all_subscrible,
    'pure_new_user_all_pay':pure_new_user_all_pay,
    'pure_new_user_all_subscrible':pure_new_user_all_subscrible

    } decimal_keys

from
(
    select

        '${date_var}' dt
        ,COALESCE(a.country_code,b.country_code,'') country_code
        ,COALESCE(a.platform,b.platform,0) platform
        ,split(c.user_os_version,'.')[1] os_version
        ,c.user_app_language app_language
        ,COALESCE(a.app_version,b.app_version,'') app_version
        ,c.utm_source
        ,c.user_type
        ,c.short_play_code
        ,c.campaign_id
        ,c.campaign_name
        ,c.cp_optimizer_group_id
        ,c.cp_optimizer
        ,c.cp_invest
        ,subscrible_type
        ,bitmap_union(to_bitmap(a.user_id)) pay_user_cnt
        ,bitmap_union(to_bitmap(if(first_subscription = 1,b.user_id,null))) subscrible_user_cnt                    --不含续订人数
        ,bitmap_union(to_bitmap(ifnull(a.user_id,if(first_subscription = 1,b.user_id,null)))) charge_user_cnt      --不含续订人数

        ,bitmap_agg(if(is_new_v3 = 1,a.user_id,null)) new_charge_user_cnt      --不含续订人数
        ,bitmap_agg(if(a.all_return_pay > 0 , a.user_id,null)) return_pay_user_cnt      --订阅退订人数
        ,bitmap_agg(if(b.all_return_subscrible > 0 , b.user_id,null)) return_subscrible_user_cnt      --订阅退订人数

        ,sum(a.all_return_pay)   all_return_pay
        ,sum(a.all_pay)   all_pay

        ,sum(b.all_return_subscrible)   all_return_subscrible
        ,sum(b.all_subscrible)   all_subscrible

        ,sum(a.pure_all_pay)   pure_all_pay
        ,sum(b.pure_all_subscrible)   pure_all_subscrible

        ,sum(if(is_new_v3 = 1,a.all_pay,0))   new_user_all_pay
        ,sum(if(is_new_v3 = 1,b.all_subscrible,0))   new_user_all_subscrible
        ,sum(if(is_new_v3 = 1 ,pure_all_pay,0))          pure_new_user_all_pay
        ,sum(if(is_new_v3 = 1 ,pure_all_subscrible,0))   pure_new_user_all_subscrible

        from   (
            select
               dt,country_code,platform,app_version, short_play_id,user_id
               ,sum(if(order_status = 5,abs(pay_amt),0))   all_return_pay
               ,sum(pay_amt)   all_pay
               ,sum(pay_net_amt) pure_all_pay
            from   dwm.dwm_trade_user_order_1d
            where dt =  '${date_var}' and order_status in (2 ,5)
            group by 1,2,3,4,5,6
         ) a
         full join
         (
            select
               dt,country_code,platform,app_version, short_play_id,user_id
               ,max(if(first_subscription = 1,1,0))  first_subscription
               ,sum(if(status = 5,abs(pay_amt),0))   all_return_subscrible
               ,sum(pay_amt)   all_subscrible
               ,sum(pay_net_amt)   pure_all_subscrible
            from   dwm.dwm_trade_user_subscribe_1d
            where dt =  '${date_var}' and status in (1,2,5)
            group by 1,2,3,4,5,6
         ) b on a.dt = b.dt and a.country_code = b.country_code and a.platform = b.platform and a.app_version = b.app_version  and a.short_play_id = b.short_play_id  and a.user_id = b.user_id
         left join user_info c on ifnull(a.user_id,b.user_id) = c.user_id
         group by 1,2,3,4,5,6,7,8,9,10,11,12,13,14,15

) t7


union all

select
    dt,country_code,platform,os_version,app_language,app_version,utm_source,user_type,short_play_code,campaign_id,campaign_name,cp_optimizer_group_id,cp_optimizer,cp_invest,subscrible_type
    ,map<varchar(20),bitmap>{'ad_user_cnt':ad_user_cnt,
                             'new_ad_user_cnt':new_ad_user_cnt}  bitmap_keys
    ,map<varchar(20),int(11)>{} int_keys
    ,map<varchar(20),decimal(20,6)>{
        'all_ad_income':all_ad_income,
        'all_ad_income_fix':all_ad_income_fix,
        'new_user_all_ad_income':new_user_all_ad_income,
        'new_user_all_ad_income_fix':new_user_all_ad_income_fix
        } decimal_keys
from (
  select
      a.dt
      ,a.country_code
      ,platform
      ,split(os_version,'.')[1] os_version
      ,app_language
      ,app_version
      ,ifnull(b.utm_source,'') utm_source
      ,b.user_type
      ,b.short_play_code
      ,ifnull(b.campaign_id,0) campaign_id
      ,ifnull(b.campaign_name,'') campaign_name
      ,b.cp_optimizer_group_id
      ,b.cp_optimizer
      ,b.cp_invest
      ,subscrible_type
      ,bitmap_union(to_bitmap(a.user_id)) ad_user_cnt
      ,bitmap_union(to_bitmap(if(is_new_v3 = 1,a.user_id,null))) new_ad_user_cnt
      ,sum(ecpm)   all_ad_income
      ,sum(if(is_new_v3 = 1,ecpm,0))   new_user_all_ad_income
      ,sum(ifnull(a.ecpm * air.rate,a.ecpm)) as all_ad_income_fix
      ,sum(if(is_new_v3 = 1,ifnull(a.ecpm * air.rate,a.ecpm),0))   new_user_all_ad_income_fix

    from   dwm.dwm_ad_user_ad_revenue_1d a
    left join user_info b on a.user_id = b.user_id
    left join dim.dim_admob_amt_fix_rate_info air on  a.dt = air.dt and  ifnull(a.country_code,'') = ifnull(air.country_code,'') and a.ad_unit_id = air.ad_unit
    where a.dt =  '${date_var}'
    group by 1,2,3,4,5,6,7,8,9,10,11,12,13,14,15

) t8


union all

select
    dt,country_code,platform,os_version,app_language,app_version,utm_source,user_type,short_play_code,campaign_id,campaign_name,cp_optimizer_group_id,cp_optimizer,cp_invest,subscrible_type
    ,map<varchar(20),bitmap>{
        'order_create_user_cnt':order_create_user_cnt,
        'order_create_fail_user_cnt':order_create_fail_user_cnt,
        'order_create_cancel_user_cnt':order_create_cancel_user_cnt
        }  bitmap_keys
    ,map<varchar(20),int(11)>{
        'order_create_cnt':order_create_cnt,
        'order_create_fail_cnt':order_create_fail_cnt,
        'order_create_cancel_cnt':order_create_cancel_cnt
    } int_keys
    ,map<varchar(20),decimal(20,6)>{} decimal_keys
from (
  select
      dt
      ,country_code
      ,platform
      ,split(os_version,'.')[1] os_version
      ,app_language
      ,app_version
      ,ifnull(b.utm_source,'') utm_source
      ,b.user_type
      ,b.short_play_code
      ,ifnull(b.campaign_id,0) campaign_id
      ,ifnull(b.campaign_name,'') campaign_name
      ,b.cp_optimizer_group_id
      ,b.cp_optimizer
      ,b.cp_invest
      ,subscrible_type
      ,bitmap_union(to_bitmap(if(order_create_cnt > 0,a.user_id,null))) order_create_user_cnt
      ,bitmap_union(to_bitmap(if(order_create_fail_cnt > 0,a.user_id,null))) order_create_fail_user_cnt
      ,bitmap_union(to_bitmap(if(order_create_cancel_cnt > 0,a.user_id,null))) order_create_cancel_user_cnt
      ,sum(order_create_cnt)           order_create_cnt
      ,sum(order_create_fail_cnt)      order_create_fail_cnt
      ,sum(order_create_cancel_cnt)    order_create_cancel_cnt
    from   dwm.dwm_trade_wide_order_create_info_1d a
    left join user_info b on a.user_id = b.user_id
    where dt =  '${date_var}'
    group by 1,2,3,4,5,6,7,8,9,10,11,12,13,14,15
) t9


union all

select
    dt,country_code,platform,os_version,app_language,app_version,utm_source,user_type,short_play_code,campaign_id,campaign_name,cp_optimizer_group_id,cp_optimizer,cp_invest,subscrible_type
    ,map<varchar(20),bitmap>{'all_session_user_cnt':all_session_user_cnt}  bitmap_keys
    ,map<varchar(20),int(11)>{
        'all_session_cnt':all_session_cnt,
        'all_session_duration':all_session_duration
        } int_keys
    ,map<varchar(20),decimal(20,6)>{} decimal_keys
from (
  select
      dt
      ,country_code
      ,platform
      ,split(os_version,'.')[1] os_version
      ,app_language
      ,app_version
      ,ifnull(b.utm_source,'') utm_source
      ,b.user_type
      ,b.short_play_code
      ,ifnull(b.campaign_id,0) campaign_id
      ,ifnull(b.campaign_name,'') campaign_name
      ,b.cp_optimizer_group_id
      ,b.cp_optimizer
      ,b.cp_invest
      ,subscrible_type
      ,bitmap_union(to_bitmap(a.user_id)) all_session_user_cnt
      ,count(DISTINCT session_id)  all_session_cnt
      ,sum(duration)   all_session_duration
    from  (
         select
         *
         ,row_number() over(partition by dt order by duration desc ) rnk
         ,count(*)     over(partition by dt) total_count
         from dwm.dwm_user_session_app_usage_duration_1d
         where dt =  '${date_var}'
    ) a
    left join user_info b on a.user_id = b.user_id
    where rnk > total_count * 0.01
    group by 1,2,3,4,5,6,7,8,9,10,11,12,13,14,15
) t10


union all

select
    dt,country_code,platform,os_version,app_language,app_version,utm_source,user_type,short_play_code,campaign_id,campaign_name,cp_optimizer_group_id,cp_optimizer,cp_invest,subscrible_type
    ,map<varchar(20),bitmap>{
        'push_user_cnt':push_user_cnt,
        'push_click_user_cnt':push_click_user_cnt
    }  bitmap_keys
    ,map<varchar(20),int(11)>{
        'push_cnt':push_cnt,
        'push_click_cnt':push_click_cnt
        } int_keys
    ,map<varchar(20),decimal(20,6)>{} decimal_keys
from (
 select
      dt
      ,country_code
      ,platform
      ,split(os_version,'.')[1] os_version
      ,app_language
      ,app_version
      ,ifnull(b.utm_source,'') utm_source
      ,b.user_type
      ,b.short_play_code
      ,ifnull(b.campaign_id,0) campaign_id
      ,ifnull(b.campaign_name,'') campaign_name
      ,b.cp_optimizer_group_id
      ,b.cp_optimizer
      ,b.cp_invest
      ,subscrible_type
      ,bitmap_union(to_bitmap(if(push_send_cnt > 0,a.user_id,null))) push_user_cnt
      ,bitmap_union(to_bitmap(if(push_open_cnt > 0,a.user_id,null))) push_click_user_cnt
      ,sum(push_send_cnt)   push_cnt
      ,sum(push_open_cnt)   push_click_cnt
    from   dwm.dwm_market_user_push_info_1d a
    left join user_info b on a.user_id = b.user_id
    where dt =  '${date_var}'
    group by 1,2,3,4,5,6,7,8,9,10,11,12,13,14,15
) t11

union all

select
    dt,country_code,platform,os_version,app_language,app_version,utm_source,user_type,short_play_code,campaign_id,campaign_name,cp_optimizer_group_id,cp_optimizer,cp_invest,subscrible_type
    ,map<varchar(20),bitmap>{'ad_impression_user_cnt':ad_impression_user_cnt}  bitmap_keys
    ,map<varchar(20),int(11)>{
        'ad_impression_cnt':ad_impression_cnt,
        'ad_impression_reward_cnt':ad_impression_reward_cnt,
        'ad_impression_interstitial_cnt':ad_impression_interstitial_cnt,
        'ad_impression_appopen_cnt':ad_impression_appopen_cnt,
        'ad_impression_native_cnt':ad_impression_native_cnt
        } int_keys
    ,map<varchar(20),decimal(20,6)>{} decimal_keys
from (

  select
      dt
      ,country_code
      ,platform
      ,split(os_version,'.')[1] os_version
      ,app_language
      ,app_version
      ,ifnull(b.utm_source,'') utm_source
      ,b.user_type
      ,b.short_play_code
      ,ifnull(b.campaign_id,0) campaign_id
      ,ifnull(b.campaign_name,'') campaign_name
      ,b.cp_optimizer_group_id
      ,b.cp_optimizer
      ,b.cp_invest
      ,subscrible_type
      ,bitmap_union(to_bitmap(a.user_id)) ad_impression_user_cnt
      ,sum(show_cnt) ad_impression_cnt
      ,sum(if(lower(ad_placement) in ('ads_unlock','daily_reward','check_in_double','continuous_ad_pop','continuous_ad_retention_pop','ads_retention_popup','unlock_choose_popup'),show_cnt,0))   ad_impression_reward_cnt
      ,sum(if(lower(ad_placement) in ('exit_immersion_page','immersion_unlock_int','immersion_free_int'),show_cnt,0))   ad_impression_interstitial_cnt
      ,sum(if(lower(ad_placement) in ('app_open'),show_cnt,0))   ad_impression_appopen_cnt
      ,sum(if(lower(ad_placement) in ('home_feed','list_feed','shorts_native'),show_cnt,0))   ad_impression_native_cnt
    from   dwm.dwm_ad_user_ad_real_impressions_1d a
    left join user_info b on a.user_id = b.user_id
    where dt =  '${date_var}'
    group by 1,2,3,4,5,6,7,8,9,10,11,12,13,14,15
) t12



union all

select
    dt,country_code,platform,os_version,app_language,app_version,utm_source,user_type,short_play_code,campaign_id,campaign_name,cp_optimizer_group_id,cp_optimizer,cp_invest,subscrible_type
    ,map<varchar(20),bitmap>{
        'ad_show_reward_user_cnt':ad_show_reward_user_cnt
        }  bitmap_keys
    ,map<varchar(20),int(11)>{
        'ad_show_cnt':ad_show_cnt,
        'ad_show_reward_cnt':ad_show_reward_cnt,
        'ad_show_interstitial_cnt':ad_show_interstitial_cnt,
        'ad_show_appopen_cnt':ad_show_appopen_cnt,
        'ad_show_native_cnt':ad_show_native_cnt
        } int_keys
    ,map<varchar(20),decimal(20,6)>{} decimal_keys
from (
  select
      dt
      ,country_code
      ,platform
      ,split(os_version,'.')[1] os_version
      ,app_language
      ,app_version
      ,ifnull(b.utm_source,'') utm_source
      ,b.user_type
      ,b.short_play_code
      ,ifnull(b.campaign_id,0) campaign_id
      ,ifnull(b.campaign_name,'') campaign_name
      ,b.cp_optimizer_group_id
      ,b.cp_optimizer
      ,b.cp_invest
      ,subscrible_type
      ,bitmap_union(to_bitmap(a.user_id)) ad_show_reward_user_cnt
      ,sum(show_cnt) ad_show_cnt
      ,sum(if(lower(ad_placement) in ('ads_unlock','daily_reward','check_in_double','continuous_ad_pop','continuous_ad_retention_pop','ads_retention_popup','unlock_choose_popup'),show_cnt,0))   ad_show_reward_cnt
      ,sum(if(lower(ad_placement) in ('exit_immersion_page','immersion_unlock_int','immersion_free_int'),show_cnt,0))   ad_show_interstitial_cnt
      ,sum(if(lower(ad_placement) in ('app_open'),show_cnt,0))   ad_show_appopen_cnt
      ,sum(if(lower(ad_placement) in ('home_feed','list_feed','shorts_native'),show_cnt,0))   ad_show_native_cnt
    from   dwm.dwm_ad_user_ad_placement_show_1d a
    left join user_info b on a.user_id = b.user_id
    where dt =  '${date_var}'
    group by 1,2,3,4,5,6,7,8,9,10,11,12,13,14,15

) t13

) t

 group by 1,2,3,4,5,6,7,8,9,10,11,12,13,14,15,16;





 /*

 CREATE TABLE `ads_bi_core_data_info_1d` (
  `dt` date NOT NULL COMMENT "日期(事件时间）",
  `md5_key` varchar(65533) NOT NULL COMMENT "国家代码",
  `country_code` varchar(10) NOT NULL COMMENT "国家代码",
  `platform` tinyint(4) NOT NULL COMMENT "手机系统（1:android 2:ios)",
  `os_version` varchar(65533) NOT NULL COMMENT "手机具体的系统版本例如 ios17,ios18等",
  `app_language` varchar(65533) NOT NULL COMMENT "界面语言",
  `app_version` varchar(65533) NOT NULL COMMENT "app版本号",
  `utm_source` varchar(65533) NOT NULL COMMENT "渠道",
  `user_type` varchar(65533) NOT NULL COMMENT "包含新增用户、新用户、老用户，可多选",
  `short_play_code` bigint(20) NOT NULL COMMENT "剧code",
  `campaign_id` varchar(512) NOT NULL COMMENT "Campaign ID",
  `campaign_name` varchar(512) NULL COMMENT "Campaign Name",
  `cp_optimizer_group_id` varchar(512) NULL COMMENT "优化师分组",
  `cp_optimizer` varchar(512) NULL COMMENT "优化师",
  `cp_invest` varchar(512) NULL COMMENT "投放方式",
  `subscrible_type` varchar(512) NULL COMMENT "订阅类型",
  `new_user_v3_cnt` bitmap NULL COMMENT "日新增",
  `new_user_campaign_v3_cnt` bitmap NULL COMMENT "归因新增",
  `new_user_v2_cnt` bitmap NULL COMMENT "全新新增",
  `new_user_natural_v3_cnt` bitmap NULL COMMENT "自然新增",
  `dau_cnt` bitmap NULL COMMENT "保活日活",
  `login_user_cnt` bitmap NULL COMMENT "登录人数",
  `parse_to_jump_user_cnt` bitmap NULL COMMENT "parse_to_jump (有 reel_id) 的人数",
  `start_to_parse_user_cnt` bitmap NULL COMMENT "start_to_parse (有 reel_id) 的人数",
  `immersion_user_cnt` bitmap NULL COMMENT "进入沉浸页的人数",
  `valid_episode_cnt` int(11) NULL COMMENT "有效播放集数",
  `all_income` decimal(20, 6) NULL COMMENT "端内+WEB站所有充值+订阅+广告等合计的收入",
  `all_income_fix` decimal(20, 6) NULL COMMENT "端内+WEB站所有充值+订阅+广告(修正)等合计的收入",
  `pure_all_income` decimal(20, 6) NULL COMMENT "总收入中扣除渠道费后的金额",
  `return_all_income` decimal(20, 6) NULL COMMENT "所有收入（订阅+广告+充值-退款)",
  `all_cost` decimal(20, 6) NULL COMMENT "买入新客消耗的成本求和，包括所有媒体渠道投放APP+WEB的消耗",
  `pure_all_cost` decimal(20, 6) NULL COMMENT "净消耗,总消耗中扣除渠道返点后的金额",
  `new_user_all_income` decimal(20, 6) NULL COMMENT "新增用户总收入",
  `new_user_all_income_fix` decimal(20, 6) NULL COMMENT "新增用户总收入修正",
  `new_user_all_pay` decimal(20, 6) NULL COMMENT "新增用户内购总收入",
  `new_user_all_subscrible` decimal(20, 6) NULL COMMENT "新增用户订阅总收入",
  `new_user_all_ad_income` decimal(20, 6) NULL COMMENT "新增用户广告总收入",
  `new_user_all_ad_income_fix` decimal(20, 6) NULL COMMENT "新增用户广告总收入修正",
  `pure_new_user_all_income` decimal(20, 6) NULL COMMENT "新增用户净收入",
  `pure_new_user_all_income_fix` decimal(20, 6) NULL COMMENT "新增用户净收入修正",
  `new_user_all_cost` decimal(20, 6) NULL COMMENT "总消耗",
  `pure_new_user_all_cost` decimal(20, 6) NULL COMMENT "新增用户所支出的净消耗",
  `all_pay` decimal(20, 6) NULL COMMENT "统计周期内端内所有付费收入（不包含订阅）",
  `pay_user_cnt` bitmap NULL COMMENT "充值总人数",
  `all_subscrible` decimal(20, 6) NULL COMMENT "订阅总收入,订阅订单产生的总收入",
  `subscrible_user_cnt` bitmap NULL COMMENT "订阅总人数",
  `all_ad_income` decimal(20, 6) NULL COMMENT "广告总收入,通过广告获得的收入",
  `all_ad_income_fix` decimal(20, 6) NULL COMMENT "广告总收入,通过广告获得的收入修正",
  `charge_user_cnt` bitmap NULL COMMENT "付费人数, 充值 + 订阅",
  `new_charge_user_cnt` bitmap NULL COMMENT "新用户付费人数, 充值 + 订阅",

  `return_subscrible_user_cnt` bitmap NULL COMMENT "订阅退订人数",
  `all_return_subscrible` decimal(20, 6) NULL COMMENT "订阅退订金额",

  `return_pay_user_cnt` bitmap NULL COMMENT "内购退订人数",
  `all_return_pay` decimal(20, 6) NULL COMMENT "内购退订金额",

  `all_return_user_cnt` bitmap NULL COMMENT "退订人数",
  `all_return_income` decimal(20, 6) NULL COMMENT "退订金额",

  `launch_user_cnt` bitmap NULL COMMENT "启动人数",
  `order_create_user_cnt` bitmap NULL COMMENT "创建订单的人数（包含充值和订阅",
  `order_create_fail_user_cnt` bitmap NULL COMMENT "创建失败人数（包含充值和订阅)",
  `order_create_cancel_user_cnt` bitmap NULL COMMENT "创建取消人数（包含充值和订阅)",
  `all_session_cnt` int(11) NULL COMMENT "总会话的次数",
  `all_session_duration` decimal(20, 6) NULL COMMENT "总人均会话的时长（排除异常值",
  `all_session_user_cnt` bitmap NULL COMMENT "总会话人数",
  `push_cnt` int(11) NULL COMMENT "Push展示次数",
  `push_user_cnt` bitmap NULL COMMENT "有展示Push的人数",
  `push_click_cnt` int(11) NULL COMMENT "Push点击次数",
  `push_click_user_cnt` bitmap NULL COMMENT "Push点击人数",
  `ad_impression_cnt` int(11) NULL COMMENT "广告场景数次数",
  `ad_impression_reward_cnt` int(11) NULL COMMENT "激励展示数",
  `ad_impression_interstitial_cnt` int(11) NULL COMMENT "插页展示数",
  `ad_impression_appopen_cnt` int(11) NULL COMMENT "开屏展示数",
  `ad_impression_native_cnt` int(11) NULL COMMENT "原生展示数",
  `ad_impression_user_cnt` bitmap NULL COMMENT "广告场景数用户数",
  `ad_show_cnt` int(11) NULL COMMENT "广告场景数次数",
  `ad_show_reward_cnt` int(11) NULL COMMENT "激励场景数",
  `ad_show_interstitial_cnt` int(11) NULL COMMENT "插页场景数",
  `ad_show_appopen_cnt` int(11) NULL COMMENT "开屏场景数",
  `ad_show_native_cnt` int(11) NULL COMMENT "插页场景数",
  `ad_show_user_cnt` bitmap NULL COMMENT "广告场景数用户数"
) ENGINE=OLAP
PRIMARY KEY(`dt`, `md5_key`)
PARTITION BY date_trunc('day', dt)
DISTRIBUTED BY HASH(`md5_key`) BUCKETS 5


 */