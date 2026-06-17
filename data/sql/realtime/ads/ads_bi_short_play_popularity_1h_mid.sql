delete from ads.`ads_bi_short_play_popularity_1h_mid` where dt =  to_date(now()) and hours = hour(now());

insert into ads.`ads_bi_short_play_popularity_1h_mid`

with match as (
        select
             a.dt
            ,a.campaign_id
            ,b.app_language
            ,b.country_code
            ,a.platform
            ,if(reg_days <=7,'新','老') user_type
            ,bitmap_agg(a.user_id)       match_unt
        from  dwd.dwd_ad_bs_ad_match_view  a
        left join (
            select user_id,reg_days,platform,app_language,country_code
            from  dwm.`dwm_user_wide_active_1d`
            where dt =  to_date(now())
            qualify row_number() over(PARTITION by user_id,platform order by lst_tm) = 1
        )  b on a.user_id = b.user_id and a.platform = b.platform
        where a.dt =  to_date(now()) and is_valid_report_v3 = 1
        group by 1,2,3,4,5,6
)


,match2 as (
  select
  a.*
  ,b.match_total_unt
  from match  a
  left join (
    select
     campaign_id
     ,country_code
     ,bitmap_union(match_unt)  match_total_unt
    from match
    group by 1,2
  ) b on a.campaign_id  = b.campaign_id and a.country_code = b.country_code
)


, cost as (
    select
     a.dt
    ,hour(now()) hours
    ,a.short_play_code
    ,a.country_code
    ,b.app_language
    ,b.user_type
    ,b.platform
    ,sum(cost_amt       * bitmap_count(match_unt)/bitmap_count(match_total_unt))  spend
    ,sum(click_cnt      * bitmap_count(match_unt)/bitmap_count(match_total_unt))  clicks
    ,sum(impress_cnt    * bitmap_count(match_unt)/bitmap_count(match_total_unt))  impressions
    from  dwm.dwm_ad_advert_place_cost_1d  a
    left join  match2                          b  on a.campaign_id = b.campaign_id and a.country_code = b.country_code
    where a.dt =  to_date(now())
    group by 1,2,3,4,5,6,7
)

, reel_play_td as (
    select
     to_date(now()) dt
    ,hour(now()) hours
    ,a.short_play_code
    ,a.country_code
    ,a.app_language
    ,if(a.reg_days <=7,'新','老') user_type
    ,a.platform
    ,bitmap_agg(a.user_id)                                                  reel_play_total_unt
    ,bitmap_agg(if(episode  = c.total_episodes,a.user_id,null))             finish_reel_play_total_unt
    from  dwm.`dwm_watch_user_reel_play_1d`  a
    left join dim.dim_short_play_id_info     c on a.short_play_code = c.short_play_code
    where a.dt <=  to_date(now())
    group by 1,2,3,4,5,6,7
)







, temp as (

select
 COALESCE(t1.hours          ,t2.hours          )           hours
,COALESCE(t1.short_play_code,t2.short_play_code)           short_play_code
,COALESCE(t1.country_code   ,t2.country_code   )           country_code
,COALESCE(t1.app_language   ,t2.app_language   )           app_language
,COALESCE(t1.user_type      ,t2.user_type      )           user_type
,COALESCE(t1.platform       ,t2.platform       )           platform
,max(t1.spend)                               spend
,max(t1.clicks)                              clicks
,max(t1.impressions)                         impressions
,bitmap_union(t2.reel_play_total_unt)        reel_play_total_unt
,bitmap_union(t2.finish_reel_play_total_unt)        finish_reel_play_total_unt




from       cost         t1
full join  reel_play_td t2 on  t1.short_play_code = t2.short_play_code and t1.country_code = t2.country_code and t1.app_language = t2.app_language and t1.user_type = t2.user_type and t1.platform = t2.platform
group by 1,2,3,4,5,6

)


select
to_date(now())  dt
,md5(concat_ws('-',hours,a.short_play_code,country_code,app_language,user_type,platform)) md5_key
,a.*
from temp                               a
