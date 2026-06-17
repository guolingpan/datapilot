set hive.auto.convert.join=false;

with test_test_bs_user as
    (select nvl(t2.`id`,t1.`id`) `id`,nvl(t2.`user_name`,t1.`user_name`) `user_name`,nvl(t2.`nick_name`,t1.`nick_name`) `nick_name`,
          nvl(t2.`first_name`,t1.`first_name`) `first_name`,nvl(t2.`last_name`,t1.`last_name`) `last_name`,nvl(t2.`phone`,t1.`phone`) `phone`,
          nvl(t2.`account`,t1.`account`) `account`,nvl(t2.`role`,t1.`role`) `role`,nvl(t2.`coins`,t1.`coins`) `coins`,nvl(t2.`bonus`,t1.`bonus`) `bonus`,
          nvl(t2.`user_id`,t1.`user_id`) `user_id`,nvl(t2.`head_picture_url`,t1.`head_picture_url`) `head_picture_url`,
          nvl(t2.`create_by`,t1.`create_by`) `create_by`,nvl(t2.`create_time`,t1.`create_time`) `create_time`,nvl(t2.`update_by`,t1.`update_by`) `update_by`,
          nvl(t2.`update_time`,t1.`update_time`) `update_time`,nvl(t2.`remark`,t1.`remark`) `remark`,nvl(t2.`tripartite_code`,t1.`tripartite_code`) `tripartite_code`,
          nvl(t2.`firebase_source`,t1.`firebase_source`) `firebase_source`,nvl(t2.`bind_time`,t1.`bind_time`) `bind_time`,
          nvl(t2.`country_name`,t1.`country_name`) `country_name`,nvl(t2.`region`,t1.`region`) `region`,nvl(t2.`region_name`,t1.`region_name`) `region_name`,
          nvl(t2.`city`,t1.`city`) `city`,nvl(t2.`postal_code`,t1.`postal_code`) `postal_code`,nvl(t2.`lat_lon`,t1.`lat_lon`) `lat_lon`,
          nvl(t2.`device_code`,t1.`device_code`) `device_code`,nvl(t2.`user_status`,t1.`user_status`) `user_status`,nvl(t2.`sex`,t1.`sex`) `sex`,
          nvl(t2.`email`,t1.`email`) `email`,nvl(t2.`device_id`,t1.`device_id`) `device_id`,nvl(t2.`ip_address`,t1.`ip_address`) `ip_address`,
          nvl(t2.`country_code`,t1.`country_code`) `country_code`,nvl(t2.`latest_active_date`,t1.`latest_active_date`) `latest_active_date`,
          nvl(t2.`platform`,t1.`platform`) `platform`,nvl(t2.`is_recharge`,t1.`is_recharge`) `is_recharge`,nvl(t2.`latest_active_ip`,t1.`latest_active_ip`) `latest_active_ip`,
          nvl(t2.`short_play_id`,t1.`short_play_id`) `short_play_id`,nvl(t2.`language_code`,t1.`language_code`) `language_code`,nvl(t2.`device_model`,t1.`device_model`) `device_model`
   from ods.ods_bs_user t1
       full outer join
   ( select `id`,`user_name`,`nick_name`,`first_name`,`last_name`,`phone`,`account`,`role`,`coins`,`bonus`,`user_id`,`head_picture_url`,`create_by`,`create_time`,`update_by`,`update_time`,
            `remark`,`tripartite_code`,`firebase_source`,`bind_time`,`country_name`,`region`,`region_name`,`city`,`postal_code`,`lat_lon`,`device_code`,`user_status`,`sex`,`email`,`device_id`,
            `ip_address`,`country_code`,`latest_active_date`,`platform`,`is_recharge`,`latest_active_ip`,`short_play_id`,language_code,device_model from ods.ods_bs_user_d where dt = '${date_var}' ) t2
           on t1.id = t2.id)

insert overwrite table ods.ods_bs_user
select `id`,`user_name`,`nick_name`,`first_name`,`last_name`,`phone`,`account`,`role`,`coins`,`bonus`,`user_id`,`head_picture_url`,`create_by`,`create_time`,`update_by`,`update_time`,
       `remark`,`tripartite_code`,`firebase_source`,`bind_time`,`country_name`,`region`,`region_name`,`city`,`postal_code`,`lat_lon`,`device_code`,`user_status`,`sex`,`email`,`device_id`,
       `ip_address`,`country_code`,`latest_active_date`,`platform`,`is_recharge`,`latest_active_ip`,`short_play_id`,language_code,device_model
from test_test_bs_user;
