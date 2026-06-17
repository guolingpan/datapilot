set hive.auto.convert.join=false;
with test_test_bs_subscription_user as (
select nvl(t2.`id`,t1.`id`) `id`,nvl(t2.`user_id`,t1.`user_id`) `user_id`,nvl(t2.`sku_id`,t1.`sku_id`) `sku_id`,nvl(t2.`product_id`,t1.`product_id`) `product_id`,nvl(t2.`platform`,t1.`platform`) `platform`,
       nvl(t2.`country_code`,t1.`country_code`) `country_code`,nvl(t2.`source`,t1.`source`) `source`,nvl(t2.`device_id`,t1.`device_id`) `device_id`,nvl(t2.`pay_amount`,t1.`pay_amount`) `pay_amount`,nvl(t2.`currency_code`,t1.`currency_code`) `currency_code`,
       nvl(t2.`dollar`,t1.`dollar`) `dollar`,nvl(t2.`order_no`,t1.`order_no`) `order_no`,nvl(t2.`pay_token`,t1.`pay_token`) `pay_token`,nvl(t2.`is_test`,t1.`is_test`) `is_test`,nvl(t2.`pay_time`,t1.`pay_time`) `pay_time`,
       nvl(t2.`start_time`,t1.`start_time`) `start_time`,nvl(t2.`end_time`,t1.`end_time`) `end_time`,nvl(t2.`end_time_real`,t1.`end_time_real`) `end_time_real`,nvl(t2.`status`,t1.`status`) `status`,nvl(t2.`first_subscription`,t1.`first_subscription`) `first_subscription`,
       nvl(t2.`first_subscription_order_no`,t1.`first_subscription_order_no`) `first_subscription_order_no`,nvl(t2.`subscription_right`,t1.`subscription_right`) `subscription_right`,nvl(t2.`receive_coins`,t1.`receive_coins`) `receive_coins`,nvl(t2.`receive_bonus`,t1.`receive_bonus`) `receive_bonus`,nvl(t2.`last_receive_day`,t1.`last_receive_day`) `last_receive_day`,
       nvl(t2.`receive_type`,t1.`receive_type`) `receive_type`,nvl(t2.`client_version`,t1.`client_version`) `client_version`,nvl(t2.`create_time`,t1.`create_time`) `create_time`,nvl(t2.`update_time`,t1.`update_time`) `update_time`,nvl(t2.`create_by`,t1.`create_by`) `create_by`,
       nvl(t2.`update_by`,t1.`update_by`) `update_by`,nvl(t2.`renewal_count`,t1.`renewal_count`) `renewal_count`,nvl(t2.`refund_count`,t1.`refund_count`) `refund_count`,nvl(t2.`origin_user_id`,t1.`origin_user_id`) `origin_user_id`,nvl(t2.`config_version`,t1.`config_version`) `config_version`,
       nvl(t2.`external_id`,t1.`external_id`) `external_id`,nvl(t2.`report`,t1.`report`) `report`,nvl(t2.`match_source`,t1.`match_source`) `match_source`,nvl(t2.`utm_source`,t1.`utm_source`) `utm_source`,nvl(t2.`naturally_install`,t1.`naturally_install`) `naturally_install`,
       nvl(t2.`introductory_amount`,t1.`introductory_amount`) `introductory_amount`,nvl(t2.`real_amount`,t1.`real_amount`) `real_amount`,nvl(t2.`real_dollar`,t1.`real_dollar`) `real_dollar`,nvl(t2.`new_subscribe_test`,t1.`new_subscribe_test`) `new_subscribe_test`,nvl(t2.`campaign_id`,t1.`campaign_id`) `campaign_id`,
       nvl(t2.`ad_match_id`,t1.`ad_match_id`) `ad_match_id`,nvl(t2.`short_play_id`,t1.`short_play_id`) `short_play_id`,nvl(t2.`episode`,t1.`episode`) `episode`,nvl(t2.`real_dollar_net`,t1.`real_dollar_net`) `real_dollar_net`,nvl(t2.`obfuscated_external_account_id`,t1.`obfuscated_external_account_id`) `obfuscated_external_account_id`,
       nvl(t2.`new_product_id`,t1.`new_product_id`) `new_product_id`,nvl(t2.`prev_pay_amount`,t1.`prev_pay_amount`) `prev_pay_amount`,nvl(t2.`marketing_campaign_id`,t1.`marketing_campaign_id`) `marketing_campaign_id`,nvl(t2.`linked_pay_token`,t1.`linked_pay_token`) `linked_pay_token`,nvl(t2.`next_sku_id`,t1.`next_sku_id`) `next_sku_id`,
       nvl(t2.`activity_id`,t1.`activity_id`) `activity_id`,nvl(t2.`del_flag`,t1.`del_flag`) `del_flag`,nvl(t2.`fee_rate`,t1.`fee_rate`) `fee_rate`,nvl(t2.`language_code`,t1.`language_code`) `language_code`
        ,nvl(t2.`coupon_id`,t1.`coupon_id`) `coupon_id`,nvl(t2.`is_retain`,t1.`is_retain`) `is_retain`,nvl(t2.`offer_id`,t1.`offer_id`) `offer_id`,nvl(t2.`order_type`,t1.`order_type`) `order_type`
        ,nvl(t2.`stripe_subscription`,t1.`stripe_subscription`) `stripe_subscription`,nvl(t2.`is_restore`,t1.`is_restore`) `is_restore`,nvl(t2.`resource_id`,t1.`resource_id`) `resource_id`
        ,nvl(t2.`audience_id`,t1.`audience_id`) `audience_id`,nvl(t2.`scene_type`,t1.`scene_type`) `scene_type`
   from ods.ods_bs_subscription_user t1 full outer join
        ( select `id`,`user_id`,`sku_id`,`product_id`,`platform`,`country_code`,`source`,`device_id`,`pay_amount`,`currency_code`,`dollar`,`order_no`,`pay_token`,`is_test`,`pay_time`,`start_time`,
                 `end_time`,`end_time_real`,`status`,`first_subscription`,`first_subscription_order_no`,`subscription_right`,`receive_coins`,`receive_bonus`,`last_receive_day`,`receive_type`,`client_version`,
                 `create_time`,`update_time`,`create_by`,`update_by`,`renewal_count`,`refund_count`,`origin_user_id`,`config_version`,`external_id`,`report`,`match_source`,`utm_source`,`naturally_install`,
                 `introductory_amount`,`real_amount`,`real_dollar`,`new_subscribe_test`,`campaign_id`,`ad_match_id`,`short_play_id`,`episode`,`real_dollar_net`,`obfuscated_external_account_id`,`new_product_id`,
                 `prev_pay_amount`,`marketing_campaign_id`,`linked_pay_token`,`next_sku_id`,`activity_id`,`del_flag`,`fee_rate`,`language_code`,coupon_id,is_retain,offer_id,order_type,stripe_subscription
                     ,is_restore,resource_id,audience_id,scene_type
          from ods.ods_bs_subscription_user_d where dt = '${date_var}' ) t2
        on t1.id = t2.id)
insert overwrite table ods.ods_bs_subscription_user
select `id`,`user_id`,`sku_id`,`product_id`,`platform`,`country_code`,`source`,`device_id`,`pay_amount`,`currency_code`,`dollar`,`order_no`,`pay_token`,`is_test`,`pay_time`,`start_time`,
`end_time`,`end_time_real`,`status`,`first_subscription`,`first_subscription_order_no`,`subscription_right`,`receive_coins`,`receive_bonus`,`last_receive_day`,`receive_type`,`client_version`,
`create_time`,`update_time`,`create_by`,`update_by`,`renewal_count`,`refund_count`,`origin_user_id`,`config_version`,`external_id`,`report`,`match_source`,`utm_source`,`naturally_install`,
`introductory_amount`,`real_amount`,`real_dollar`,`new_subscribe_test`,`campaign_id`,`ad_match_id`,`short_play_id`,`episode`,`real_dollar_net`,`obfuscated_external_account_id`,`new_product_id`,
`prev_pay_amount`,`marketing_campaign_id`,`linked_pay_token`,`next_sku_id`,`activity_id`,`del_flag`,`fee_rate`,`language_code`,coupon_id,is_retain,offer_id,order_type,stripe_subscription,is_restore,resource_id,audience_id,scene_type
    from test_test_bs_subscription_user;
