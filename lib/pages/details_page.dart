import 'dart:io';
import 'dart:typed_data';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cool_alert/cool_alert.dart';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:image_gallery_saver/image_gallery_saver.dart';
import 'package:permission_handler/permission_handler.dart';

import 'package:provider/provider.dart';

import 'package:sliding_up_panel/sliding_up_panel.dart';
import 'package:wallique/bloc/ads_bloc.dart';
import 'package:wallique/bloc/data_bloc.dart';
import 'package:wallpaper/wallpaper.dart';
import 'package:wallique/bloc/internet_bloc.dart';
import 'package:wallique/bloc/sign_in_bloc.dart';
import 'package:wallique/bloc/user_bloc.dart';
import 'package:wallique/models/config_file.dart';
import 'package:wallique/models/wallpaper_model.dart' as WALL;
import 'package:wallique/pages/no_internet_page.dart';
import 'package:wallique/utils/dialog.dart';

