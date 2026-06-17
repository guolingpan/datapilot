set hive.auto.convert.join=false;
with test_test_bs_order as (
select nvl(t2.`id`,t1.`id`) `id`,nvl(t2.`sku_id`,t1.`sku_id`) `sku_id`,nvl(t2.`pay_amount`,t1.`pay_amount`) `pay_amount`,nvl(t2.`create_by`,t1.`create_by`) `create_by`,
       nvl(t2.`create_time`,t1.`create_time`) `create_time`,nvl(t2.`update_by`,t1.`update_by`) `update_by`,nvl(t2.`update_time`,t1.`update_time`) `update_time`,
       nvl(t2.`remark`,t1.`remark`) `remark`,nvl(t2.`user_id`,t1.`user_id`) `user_id`,nvl(t2.`order_no`,t1.`order_no`) `order_no`,nvl(t2.`pay_time`,t1.`pay_time`) `pay_time`,
       nvl(t2.`order_status`,t1.`order_status`) `order_status`,nvl(t2.`sku_type`,t1.`sku_type`) `sku_type`,nvl(t2.`platform`,t1.`platform`) `platform`,nvl(t2.`coins`,t1.`coins`) `coins`,
       nvl(t2.`give_coins`,t1.`give_coins`) `give_coins`,nvl(t2.`is_test`,t1.`is_test`) `is_test`,nvl(t2.`report`,t1.`report`) `report`,
       nvl(t2.`naturally_install`,t1.`naturally_install`) `naturally_install`,nvl(t2.`currency`,t1.`currency`) `currency`,nvl(t2.`quantity`,t1.`quantity`) `quantity`,
       nvl(t2.`pay_token`,t1.`pay_token`) `pay_token`,nvl(t2.`signature`,t1.`signature`) `signature`,nvl(t2.`dollar`,t1.`dollar`) `dollar`,nvl(t2.`is_retain`,t1.`is_retain`) `is_retain`,
       nvl(t2.`given_coin_type`,t1.`given_coin_type`) `given_coin_type`,nvl(t2.`client_version`,t1.`client_version`) `client_version`,
       nvl(t2.`config_version`,t1.`config_version`) `config_version`,nvl(t2.`external_id`,t1.`external_id`) `external_id`,nvl(t2.`utm_source`,t1.`utm_source`) `utm_source`,
       nvl(t2.`match_source`,t1.`match_source`) `match_source`,nvl(t2.`order_type`,t1.`order_type`) `order_type`,nvl(t2.`campaign_id`,t1.`campaign_id`) `campaign_id`,
       nvl(t2.`ad_match_id`,t1.`ad_match_id`) `ad_match_id`,nvl(t2.`short_play_id`,t1.`short_play_id`) `short_play_id`,nvl(t2.`episode`,t1.`episode`) `episode`
        ,nvl(t2.`del_flag`,t1.`del_flag`) `del_flag`,nvl(t2.`real_dollar_net`,t1.`real_dollar_net`) `real_dollar_net`,nvl(t2.`fee_rate`,t1.`fee_rate`) `fee_rate`,nvl(t2.`language_code`,t1.`language_code`) `language_code`
        ,nvl(t2.`coupon_id`,t1.`coupon_id`) `coupon_id`,nvl(t2.`campaign_id_v5`,t1.`campaign_id_v5`) `campaign_id_v5`,nvl(t2.`ad_match_id_v5`,t1.`ad_match_id_v5`) `ad_match_id_v5`
        ,nvl(t2.`strategy_id`,t1.`strategy_id`) `strategy_id`,nvl(t2.`activity_id`,t1.`activity_id`) `activity_id`,nvl(t2.`country_code`,t1.`country_code`) `country_code`
        ,nvl(t2.`product_id`,t1.`product_id`) `product_id`,nvl(t2.`sku1_id`,t1.`sku1_id`) `sku1_id`
from ods.ods_bs_order t1 full outer join
    ( select `id`,`sku_id`,`pay_amount`,`create_by`,`create_time`,`update_by`,`update_time`,`remark`,`user_id`,`order_no`,`pay_time`,`order_status`,`sku_type`,`platform`,`coins`,`give_coins`,
             `is_test`,`report`,`naturally_install`,`currency`,`quantity`,`pay_token`,`signature`,`dollar`,`is_retain`,`given_coin_type`,`client_version`,`config_version`,`external_id`,
             `utm_source`,`match_source`,`order_type`,`campaign_id`,`ad_match_id`,`short_play_id`,`episode`,del_flag,real_dollar_net,fee_rate,language_code,coupon_id
      ,campaign_id_v5,ad_match_id_v5,strategy_id,activity_id,country_code,product_id,sku1_id
      from ods.ods_bs_order_d where dt = '${date_var}' ) t2 on t1.id = t2.id)
insert overwrite table ods.ods_bs_order
select `id`,`sku_id`,`pay_amount`,`create_by`,`create_time`,`update_by`,`update_time`,`remark`,`user_id`,`order_no`,`pay_time`,`order_status`,`sku_type`,
   `platform`,`coins`,`give_coins`,`is_test`,`report`,`naturally_install`,`currency`,`quantity`,`pay_token`,`signature`,`dollar`,`is_retain`,`given_coin_type`,`client_version`,`config_version`,
   `external_id`,`utm_source`,`match_source`,`order_type`,`campaign_id`,`ad_match_id`,`short_play_id`,`episode`,del_flag,real_dollar_net,fee_rate,language_code,coupon_id
        ,campaign_id_v5,ad_match_id_v5,strategy_id,activity_id,country_code,product_id,sku1_id
from test_test_bs_order;