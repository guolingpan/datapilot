truncate table dwd.dwd_app_event_active_user_1d partition(p${date_var});
truncate table dws.dws_user_behavior_1d partition(p${date_var});
truncate table dwd.dwd_app_event_ad_income_1d partition(p${date_var});
truncate table dwd.dwd_app_event_all_ad_impressions_1d partition(p${date_var});