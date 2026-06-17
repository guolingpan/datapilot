



  
 insert overwrite dws.`dws_ad_user_admatch_td` partition (dt='${date_var}') 
 select '${date_var}' as dt ,
         user_id,
         platform,device_id,  
         app_version,
         campaign_id,
         ad_id,
         cp_channel,cp_invest,
         cp_campaign_name,cp_account_id,cp_optimizer,cp_optimizer_group_id,cp_group_leader_type,cp_role_type,
         cp_short_play_code,
         create_time ,
         now() as etl_tm 
 from (
  select user_id,
         platform,device_id,  
         app_version,
         campaign_id,
         ad_id,
         cp_channel,cp_invest,
         cp_campaign_name,cp_account_id,cp_optimizer,cp_optimizer_group_id,cp_group_leader_type,cp_role_type,
         cp_short_play_code,
         create_time ,
         row_number()over(partition by user_id order by dt desc) as rank_desc 
         
  from   dwd.dwd_ad_bs_ad_match_view   
  where dt>='2025-04-19' and dt<='${date_var}'
  and is_valid_report_v3=1
  )  a where rank_desc=1 
 
 