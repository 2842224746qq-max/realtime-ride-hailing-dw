CREATE DATABASE IF NOT EXISTS trip DEFAULT CHARACTER SET utf8;
USE trip;
/*
 Navicat Premium Data Transfer

 Source Server         : localhost
 Source Server Type    : MySQL
 Source Server Version : 50720
 Source Host           : localhost:3306
 Source Schema         : trip

 Target Server Type    : MySQL
 Target Server Version : 50720
 File Encoding         : 65001

 Date: 12/07/2023 22:52:19
*/

SET NAMES utf8mb4;
SET FOREIGN_KEY_CHECKS = 0;

-- ----------------------------
-- Table structure for activity
-- ----------------------------
DROP TABLE IF EXISTS `activity`;
CREATE TABLE `activity` (
  `activity_id` bigint(20) NOT NULL AUTO_INCREMENT COMMENT '主键',
  `cid` varchar(64) NOT NULL COMMENT '企业ID',
  `name` varchar(50) NOT NULL COMMENT '活动名称',
  `type` varchar(20) NOT NULL COMMENT '活动类型 BUBBLE：冒泡',
  `start_time` datetime NOT NULL COMMENT '开始时间',
  `end_time` datetime NOT NULL COMMENT '结束时间',
  `is_default` int(11) DEFAULT NULL,
  `status` tinyint(4) DEFAULT '0' COMMENT '活动状态 0-草稿、1-待启用 2-暂停 3-下线 4-灰度 5-上线',
  `is_delete` tinyint(4) DEFAULT '0' COMMENT '是否删除 0-未删除、1-删除',
  `creator_id` varchar(50) NOT NULL COMMENT '创建者id',
  `nick_name` varchar(50) DEFAULT NULL COMMENT '创建者名称',
  `update_user_id` varchar(50) NOT NULL COMMENT '最后修改人id',
  `update_nick_name` varchar(50) DEFAULT NULL COMMENT '最后修改人名称',
  `gmt_create` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `gmt_modified` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  PRIMARY KEY (`activity_id`)
) ENGINE=InnoDB AUTO_INCREMENT=917 DEFAULT CHARSET=utf8 COMMENT='营销活动';

-- ----------------------------
-- Table structure for complaint
-- ----------------------------
DROP TABLE IF EXISTS `complaint`;
CREATE TABLE `complaint` (
  `complaint_id` bigint(20) NOT NULL AUTO_INCREMENT COMMENT '投诉ID (主键)',
  `order_id` bigint(20) NOT NULL COMMENT '订单ID (外键，关联订单表)',
  `passenger_id` bigint(20) NOT NULL COMMENT '乘客ID (外键，关联乘客表)',
  `driver_id` bigint(20) NOT NULL COMMENT '司机ID (外键，关联司机表)',
  `complaint_type` varchar(50) NOT NULL COMMENT '投诉类型',
  `description` varchar(255) DEFAULT NULL COMMENT '投诉描述',
  `status` tinyint(4) DEFAULT '0' COMMENT '投诉状态',
  `timestamp` datetime NOT NULL COMMENT '投诉时间',
  PRIMARY KEY (`complaint_id`),
  KEY `order_id` (`order_id`),
  KEY `passenger_id` (`passenger_id`),
  KEY `driver_id` (`driver_id`),
  CONSTRAINT `complaint_ibfk_1` FOREIGN KEY (`order_id`) REFERENCES `order` (`order_id`),
  CONSTRAINT `complaint_ibfk_2` FOREIGN KEY (`passenger_id`) REFERENCES `passenger` (`passenger_id`),
  CONSTRAINT `complaint_ibfk_3` FOREIGN KEY (`driver_id`) REFERENCES `driver` (`driver_id`)
) ENGINE=InnoDB AUTO_INCREMENT=2233 DEFAULT CHARSET=utf8 COMMENT='投诉表';

-- ----------------------------
-- Table structure for driver
-- ----------------------------
DROP TABLE IF EXISTS `driver`;
CREATE TABLE `driver` (
  `driver_id` bigint(20) NOT NULL AUTO_INCREMENT COMMENT '司机ID (主键)',
  `name` varchar(50) NOT NULL COMMENT '司机姓名',
  `phone` varchar(20) NOT NULL COMMENT '司机电话号码',
  `email` varchar(100) NOT NULL COMMENT '司机电子邮件',
  `license_number` varchar(50) NOT NULL COMMENT '司机驾驶执照号码',
  PRIMARY KEY (`driver_id`)
) ENGINE=InnoDB AUTO_INCREMENT=101 DEFAULT CHARSET=utf8 COMMENT='司机表';

-- ----------------------------
-- Table structure for order
-- ----------------------------
DROP TABLE IF EXISTS `order`;
CREATE TABLE `order` (
  `order_id` bigint(20) NOT NULL AUTO_INCREMENT COMMENT '订单ID (主键)',
  `passenger_id` bigint(20) NOT NULL COMMENT '乘客ID (外键，关联乘客表)',
  `driver_id` bigint(20) NOT NULL COMMENT '司机ID (外键，关联司机表)',
  `city` varchar(100) NOT NULL COMMENT '城市',
  `pickup_location` varchar(100) NOT NULL COMMENT '起始地点',
  `dropoff_location` varchar(100) NOT NULL COMMENT '目的地点',
  `estimated_amount` decimal(10,2) NOT NULL COMMENT '预估金额',
  `actual_amount` decimal(10,2) NOT NULL COMMENT '实际支付金额',
  `status` tinyint(4) DEFAULT '0' COMMENT '订单状态 0 冒泡 1 呼叫 2 司机接单 3 乘客上车 4 载客 5 订单完成 6 订单支付，7 订单评价 ，8 司机取消，9 乘客取消',
  `start_time` datetime NOT NULL COMMENT '开始时间',
  `end_time` datetime NOT NULL COMMENT '结束时间',
  PRIMARY KEY (`order_id`),
  KEY `passenger_id` (`passenger_id`),
  KEY `driver_id` (`driver_id`),
  CONSTRAINT `order_ibfk_1` FOREIGN KEY (`passenger_id`) REFERENCES `passenger` (`passenger_id`),
  CONSTRAINT `order_ibfk_2` FOREIGN KEY (`driver_id`) REFERENCES `driver` (`driver_id`)
) ENGINE=InnoDB AUTO_INCREMENT=146873 DEFAULT CHARSET=utf8 COMMENT='订单表';

-- ----------------------------
-- Table structure for passenger
-- ----------------------------
DROP TABLE IF EXISTS `passenger`;
CREATE TABLE `passenger` (
  `passenger_id` bigint(20) NOT NULL AUTO_INCREMENT COMMENT '乘客ID (主键)',
  `name` varchar(50) NOT NULL COMMENT '乘客姓名',
  `phone` varchar(20) NOT NULL COMMENT '乘客电话号码',
  `email` varchar(100) NOT NULL COMMENT '乘客电子邮件',
  `address` varchar(100) NOT NULL COMMENT '乘客地址',
  PRIMARY KEY (`passenger_id`)
) ENGINE=InnoDB AUTO_INCREMENT=10301 DEFAULT CHARSET=utf8 COMMENT='乘客表';

-- ----------------------------
-- Table structure for prize
-- ----------------------------
DROP TABLE IF EXISTS `prize`;
CREATE TABLE `prize` (
  `prize_id` bigint(20) NOT NULL AUTO_INCREMENT COMMENT '奖品ID',
  `cid` varchar(64) NOT NULL COMMENT '企业ID',
  `name` varchar(50) NOT NULL COMMENT '奖品名称',
  `type` varchar(20) NOT NULL COMMENT '奖品类型',
  `module` tinyint(4) NOT NULL DEFAULT '0' COMMENT '奖品发放方式 0：智能 1手动',
  `status` tinyint(4) DEFAULT '0' COMMENT '奖品状态 0-停用、1-启用',
  `is_delete` tinyint(4) DEFAULT '0' COMMENT '是否删除 0-未删除、1-删除',
  `creator_id` varchar(50) NOT NULL COMMENT '创建者id',
  `nick_name` varchar(50) DEFAULT NULL COMMENT '创建者名称',
  `update_user_id` varchar(50) NOT NULL COMMENT '最后修改人id',
  `update_nick_name` varchar(50) DEFAULT NULL COMMENT '最后修改人名称',
  `gmt_create` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `gmt_modified` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  PRIMARY KEY (`prize_id`)
) ENGINE=InnoDB AUTO_INCREMENT=471 DEFAULT CHARSET=utf8 COMMENT='奖品配置';

-- ----------------------------
-- Table structure for record
-- ----------------------------
DROP TABLE IF EXISTS `record`;
CREATE TABLE `record` (
  `record_id` bigint(20) NOT NULL AUTO_INCREMENT,
  `passenger_id` bigint(20) NOT NULL COMMENT '乘客ID (外键，关联乘客表)',
  `activity_id` bigint(20) NOT NULL COMMENT '活动ID',
  `prize_id` bigint(20) NOT NULL COMMENT '券ID',
  `order_id` bigint(20) NOT NULL COMMENT '订单ID (外键，关联订单表)',
  `money` decimal(16,2) DEFAULT '0.00' COMMENT '券金额',
  `record_status` tinyint(4) DEFAULT '0' COMMENT '券状态 1 发放  2 核销',
  `is_delete` tinyint(4) DEFAULT '0' COMMENT ' 0-1',
  `gmt_create` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP,
  `gmt_modified` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (`record_id`),
  KEY `passenger_id` (`passenger_id`),
  KEY `activity_id` (`activity_id`),
  KEY `prize_id` (`prize_id`),
  KEY `order_id` (`order_id`),
  CONSTRAINT `record_ibfk_1` FOREIGN KEY (`passenger_id`) REFERENCES `passenger` (`passenger_id`),
  CONSTRAINT `record_ibfk_2` FOREIGN KEY (`activity_id`) REFERENCES `activity` (`activity_id`),
  CONSTRAINT `record_ibfk_3` FOREIGN KEY (`prize_id`) REFERENCES `prize` (`prize_id`),
  CONSTRAINT `record_ibfk_4` FOREIGN KEY (`order_id`) REFERENCES `order` (`order_id`)
) ENGINE=InnoDB AUTO_INCREMENT=719260 DEFAULT CHARSET=utf8 COMMENT='流水记录';

-- ----------------------------
-- Table structure for review
-- ----------------------------
DROP TABLE IF EXISTS `review`;
CREATE TABLE `review` (
  `review_id` bigint(20) NOT NULL AUTO_INCREMENT COMMENT '评价ID (主键)',
  `order_id` bigint(20) NOT NULL COMMENT '订单ID (外键，关联订单表)',
  `passenger_id` bigint(20) NOT NULL COMMENT '乘客ID (外键，关联乘客表)',
  `driver_id` bigint(20) NOT NULL COMMENT '司机ID (外键，关联司机表)',
  `rating` int(11) NOT NULL COMMENT '评分',
  `comment` varchar(255) DEFAULT NULL COMMENT '评价评论',
  `timestamp` datetime NOT NULL COMMENT '评价时间',
  PRIMARY KEY (`review_id`),
  KEY `order_id` (`order_id`),
  KEY `passenger_id` (`passenger_id`),
  KEY `driver_id` (`driver_id`),
  CONSTRAINT `review_ibfk_1` FOREIGN KEY (`order_id`) REFERENCES `order` (`order_id`),
  CONSTRAINT `review_ibfk_2` FOREIGN KEY (`passenger_id`) REFERENCES `passenger` (`passenger_id`),
  CONSTRAINT `review_ibfk_3` FOREIGN KEY (`driver_id`) REFERENCES `driver` (`driver_id`)
) ENGINE=InnoDB AUTO_INCREMENT=12313 DEFAULT CHARSET=utf8 COMMENT='评价表';

-- ----------------------------

SET FOREIGN_KEY_CHECKS = 1;
