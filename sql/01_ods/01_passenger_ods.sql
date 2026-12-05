-- 创建paimon catalog
CREATE CATALOG paimon_catalog WITH (
    'type'='paimon',
    'warehouse'='${PAIMON_WAREHOUSE}'
);

-- 切换catalog
USE CATALOG paimon_catalog;
CREATE DATABASE IF NOT EXISTS ods;

-- 1、创建flinkcdc source表
CREATE TEMPORARY TABLE ods.passenger_cdc (
    `passenger_id` BIGINT NOT NULL COMMENT '乘客ID (主键)',
    `name` STRING NOT NULL COMMENT '乘客姓名',
    `phone` STRING NOT NULL COMMENT '乘客电话号码',
    `email` STRING NOT NULL COMMENT '乘客电子邮件',
    `address` STRING NOT NULL COMMENT '乘客地址',
    PRIMARY KEY ( `passenger_id` ) NOT ENFORCED
) WITH (
  'connector' = 'mysql-cdc', -- 只能用于读取数据
  'hostname' = '${MYSQL_HOST}',
  'port' = '${MYSQL_PORT}',
  'username' = '${MYSQL_CDC_USER}',
  'password' = '${MYSQL_CDC_PASSWORD}',
  'database-name' = '${MYSQL_DATABASE}',
  'table-name' = 'passenger'
);

-- 创建paimon表
CREATE TABLE if not exists ods.ods_passenger (
    `passenger_id` BIGINT NOT NULL COMMENT '乘客ID (主键)',
    `name` STRING NOT NULL COMMENT '乘客姓名',
    `phone` STRING NOT NULL COMMENT '乘客电话号码',
    `email` STRING NOT NULL COMMENT '乘客电子邮件',
    `address` STRING NOT NULL COMMENT '乘客地址',
    PRIMARY KEY ( `passenger_id` ) NOT ENFORCED
) COMMENT '乘客表';

-- 设置checkpoint的间隔时间
SET 'execution.checkpointing.interval' = '10 s';

--通过flink cdc实时采集数据，将数据写入paimon表中
insert into ods.ods_passenger
select * from ods.passenger_cdc;
