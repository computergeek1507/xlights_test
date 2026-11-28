import 'dart:async';
import 'dart:convert';

import 'package:xlights_test/controller.dart';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:xlights_test/controllerports.dart';

final dio = Dio();

Future<String> getBaseUrl() async {
  final prefs = await SharedPreferences.getInstance();
  final ip = prefs.getString('ip') ?? '127.0.0.1';
  final port = prefs.getString('port') ?? '49913';
  var url = "http://$ip:$port";
  return url;
}

/// Turns a failed xLights request into a message a user can act on.
String describeXLightsError(Object? error) {
  if (error is DioException) {
    final u = error.requestOptions.uri;
    final url = '${u.scheme}://${u.host}:${u.port}${u.path}';
    final response = error.response;
    if (response != null) {
      final code = response.statusCode;
      String body = '';
      final data = response.data;
      if (data is Map && data['msg'] != null) {
        body = data['msg'].toString();
      } else if (data is String) {
        try {
          final decoded = json.decode(data);
          body = decoded is Map && decoded['msg'] != null ? decoded['msg'].toString() : data;
        } catch (_) {
          body = data;
        }
      }
      if (code == 503 && body.isNotEmpty) {
        return 'xLights returned an error (503): ${body.trim()}';
      }
      return 'xLights returned HTTP $code${body.isNotEmpty ? ': ${body.trim()}' : ''}\n$url';
    }
    switch (error.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
        return 'Timed out connecting to xLights at $url.\nCheck the IP/port in Settings and that the xLights API is enabled.';
      case DioExceptionType.connectionError:
        return 'Could not connect to xLights at $url.\n${error.error ?? error.message ?? ''}';
      default:
        return 'Request to xLights failed: ${error.message ?? error.error ?? error.type}\n$url';
    }
  }
  if (error is FormatException || error is TypeError) {
    return 'Unexpected response from xLights: $error';
  }
  return error?.toString() ?? 'Unknown error';
}

/// xLights replies with "application/json; utf-8", which Dio may or may not
/// decode itself depending on version, so accept either form.
dynamic decodeBody(dynamic data) => data is String ? json.decode(data) : data;

Future<List<Controller>> getControllers() async {
  final baseurl = await getBaseUrl();
  final fullURL = '$baseurl/getControllers';
  //final dio = Dio();
  final response = await dio.get(fullURL);
  //print(response.data);
  if (response.statusCode == 200) {
    return (decodeBody(response.data) as List)
      .map((data) => Controller.fromJson(data))
      .toList();
  } else {
    throw Exception('Failed to load Controller');
  }
}

Future<bool> uploadControllerConfig(String? address) async {
  final baseurl = await getBaseUrl();
  final fullURL = '$baseurl/uploadController?ip=$address';
  final response = await dio.get(fullURL);
  //print(response.data);
  if (response.statusCode == 200) {
    return true;
  } else {
    throw Exception('Failed to load Controller'); 
  }
 //return false;
}

Future<ControllerPorts> getModelsOnController(String? address) async {
  final baseurl = await getBaseUrl();
  final fullURL = '$baseurl/getControllerPortMap?ip=$address';
  final response = await dio.get(fullURL);  
  if (response.statusCode == 200) {
    // print('received: ${response.body}');
    return (ControllerPorts.fromJson(decodeBody(response.data)));
  } else {
    throw Exception('Failed to load data from server');
  }
}

Future<List<String>> getModels() async {
  final baseurl = await getBaseUrl();
  final fullURL = '$baseurl/getModels';
  final response = await dio.get(fullURL);  
  if (response.statusCode == 200) {
    // print('received: ${response.body}');
    List<dynamic> rawTags = decodeBody(response.data);
    List<String> tags = rawTags.map(
      (item) {
        return item as String;
      },
    ).toList();
    return tags;
  } else {
    throw Exception('Failed to load data from server');
  }
}

Future<Map<String, dynamic>> getModel(String? name) async {
  final baseurl = await getBaseUrl();
  final fullURL = '$baseurl/getModel?model=$name';
  final response = await dio.get(fullURL);  
  if (response.statusCode == 200) {
    // print('received: ${response.body}');
    return decodeBody(response.data) as Map<String, dynamic>;
  } else {
    throw Exception('Failed to load data from server');
  }
}

Future<String> getVersion() async {
  final baseurl = await getBaseUrl();
  final fullURL = '$baseurl/getVersion';
  try {
    final response = await dio.get(fullURL);
    //print(response.data);
    if (response.statusCode == 200) {
      return response.data;
    } else {
      throw Exception('Failed to load version');
    }
  } catch (e) {
    return '';
  }
}

Future<String> getShowFolder() async {
  final baseurl = await getBaseUrl();
  final fullURL = '$baseurl/getShowFolder';
  final response = await dio.get(fullURL);
  //print(response.data);
  if (response.statusCode == 200) {
    return response.data;
  } else {
    throw Exception('Failed to load Controller');
  }
 //return false;
}

Future<bool> setModelController(String? model, int controllerIndex ) async {
  final baseurl = await getBaseUrl();
  final fullURL = '$baseurl/setModelProperty?model=$model&key=Controller&data=$controllerIndex';
  //final fullURL = '$baseurl/uploadController?ip=$address';
  final response = await dio.get(fullURL);
  //print(response.data);
  if (response.statusCode == 200) {
    return true;
  } else {
    throw Exception('Failed to load Controller'); 
  }
 //return false;
}

Future<bool> setModelControllerPort(String? model, int controllerport ) async {
  final baseurl = await getBaseUrl();
  ///setModelProperty?model=${values.model}&key=ModelControllerConnectionPort&data=${values.port}
  final fullURL = '$baseurl/setModelProperty?model=$model&key=ModelControllerConnectionPort&data=$controllerport';
  //final fullURL = '$baseurl/uploadController?ip=$address';
  final response = await dio.get(fullURL);
  //print(response.data);
  if (response.statusCode == 200) {
    return true;
  } else {
    throw Exception('Failed to set Controller port'); 
  }
 //return false;
}

Future<bool> setModelModelChain(String? model, String chainIndex ) async {
  final baseurl = await getBaseUrl();
  ///setModelProperty?model=${values.model}&key=ModelControllerConnectionPort&data=${values.port}
  final fullURL = '$baseurl/setModelProperty?model=$model&key=ModelChain&data=$chainIndex';
  //final fullURL = '$baseurl/uploadController?ip=$address';
  final response = await dio.get(fullURL);
  //print(response.data);
  if (response.statusCode == 200) {
    return true;
  } else {
    throw Exception('Failed to set Model Chain'); 
  }
 //return false;
}

Future<bool> setModelControllerSmartRemote(String? model, int smartRemote ) async {
  final baseurl = await getBaseUrl();
  ///setModelProperty?model=${values.model}&key=ModelControllerConnectionPort&data=${values.port}
  final fullURL = '$baseurl/setModelProperty?model=$model&key=SmartRemote&data=$smartRemote';
  //final fullURL = '$baseurl/uploadController?ip=$address';
  final response = await dio.get(fullURL);
  //print(response.data);
  if (response.statusCode == 200) {
    return true;
  } else {
    throw Exception('Failed to set Model SmartRemote'); 
  }
 //return false;
}

Future<bool> setModelControllerProtocol(String? model, int protocol ) async {
  final baseurl = await getBaseUrl();
  ///setModelProperty?model=${values.model}&key=ModelControllerConnectionPort&data=${values.port}
  final fullURL = '$baseurl/setModelProperty?model=$model&key=ModelControllerConnectionProtocol&data=$protocol';
  //final fullURL = '$baseurl/uploadController?ip=$address';
  final response = await dio.get(fullURL);
  //print(response.data);
  if (response.statusCode == 200) {
    return true;
  } else {
    throw Exception('Failed to set Model Controller Protocol'); 
  }
 //return false;
}

Future<bool> setModelControllerSmartRemoteType(String? model, int smartRemoteType ) async {
  final baseurl = await getBaseUrl();
  ///setModelProperty?model=${values.model}&key=ModelControllerConnectionPort&data=${values.port}
  final fullURL = '$baseurl/setModelProperty?model=$model&key=SmartRemoteType&data=$smartRemoteType';
  //final fullURL = '$baseurl/uploadController?ip=$address';
  final response = await dio.get(fullURL);
  //print(response.data);
  if (response.statusCode == 200) {
    return true;
  } else {
    throw Exception('Failed to set Model SmartRemote Type'); 
  }
 //return false;
}

/*
import axios from "axios";

import AsyncStorage from '@react-native-async-storage/async-storage';

const xLightsServer = axios.create({
   baseURL: `http://127.0.0.1:49913`,
});

export async  function getBaseUrl() {
    const ip = await AsyncStorage.getItem('@ip');
    const port = await AsyncStorage.getItem('@port');
    var url = `http://${ip}:${port}`;
    return url;
  }

  xLightsServer.interceptors.request.use( async config => { 
    config.baseURL=await getBaseUrl(); 
    return config; 
}, error => Promise.reject(error) );

export const getVersion = async (callback, failcallback) => {
    try {
    const response = await xLightsServer.get(
        `/getVersion`
        );
        console.log("received: ", response.data);
        callback(response.data);  
    } catch (err) {
        failcallback(err)
    }
};

export const getShowFolder = async (callback, failcallback) => {
    try {
        const response = await xLightsServer.get(
            `/getShowFolder`
            );
            //console.log("received: ", response.data);
            callback(response.data);  
        } catch (err) {
            failcallback(err)
        }
 };

export const getControllers = async (callback) => {
const response = await xLightsServer.get(
    `/getControllers`
    );
    //console.log("received: ", response.data);
    callback(response.data);  
    };

export const getModelsOnController = async (values, callback) => {
    const response = await xLightsServer.get(
        `/getControllerPortMap?ip=${values}`
        );
        //console.log("received: ", response.data);
        callback(response.data);  
        };

export const getModels = async (callback) => {
    const response = await xLightsServer.get(
        `/getModels`
        );
        //console.log("received: ", response.data);
        callback(response.data);  
        };

export const getModel = async (values, callback) => {
    const response = await xLightsServer.get(
        `/getModel?model=${values}`
        );
        //console.log("received: ", response.data);
        callback(response.data);  
        };

export const uploadController = async (values, callback) => {
    console.log("sent: ", values);
    const response = await xLightsServer.get(
        `/uploadController?ip=${values}`
        );
        console.log("received: ", response.data);
        callback(response.data);  
        };

    export const setModelControllerPort = async (values, callback) => {
        try {
            console.log(values);  
            const response = await xLightsServer.get(
                `/setModelProperty?model=${values.model}&key=ModelControllerConnectionPort&data=${values.port}`
                );
                console.log("received: ", response.data);
                callback();
                
            } catch (err) {
                console.log(err);
            }
        //console.log("sent: ", values);
    };

    export const setModelController = async (values, callback) => {
        try {
            const response = await xLightsServer.get(
                `/setModelProperty?model=${values.model}&key=Controller&data=${values.controller}`
                );
                callback();
                
            } catch (err) {
                console.log(err);
            }
        console.log("sent: ", values);
    };

    export const setModelControllerProtocol = async (values, callback) => {
        try {
            const response = await xLightsServer.get(
                `/setModelProperty?model=${values.model}&key=ModelControllerConnectionProtocol&data=${values.protocol}`
                );
                callback();
                
            } catch (err) {
                console.log(err);
            }
        console.log("sent: ", values);
    };

    export const setModelModelChain = async (values, callback, failcallback) => {
        try {
            const response = await xLightsServer.get(
                `/setModelProperty?model=${values.model}&key=ModelChain&data=${values.modelchanin}`
                );
                console.log("received: ", response.data);
                callback(response.data);  
                
            } catch (err) {
                failcallback(err)
            }
        console.log("sent: ", values);
    };

    export const setModelSmartRemote = async (values, callback, failcallback) => {
        try {
            const response = await xLightsServer.get(
                `/setModelProperty?model=${values.model}&key=SmartRemote&data=${values.smartremote}`
                );
                console.log("received: ", response.data);
                callback(response.data);  
                
            } catch (err) {
                failcallback(err)
            }
        console.log("sent: ", values);
    };

    export const setModelSmartRemoteType = async (values, callback, failcallback) => {
        try {
            const response = await xLightsServer.get(
                `/setModelProperty?model=${values.model}&key=SmartRemoteType&data=${values.smartremotetype}`
                );
                console.log("received: ", response.data);
                callback(response.data);  
                
            } catch (err) {
                failcallback(err)
            }
        console.log("sent: ", values);
    };

        

export default xLightsServer;
*/

/// Shown in place of data when an xLights request fails.
class XLightsErrorText extends StatelessWidget {
  const XLightsErrorText(this.error, {super.key});
  final Object? error;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text('Not Connected to xLights',
              style: TextStyle(fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          SelectableText(describeXLightsError(error), textAlign: TextAlign.center),
        ],
      ),
    );
  }
}
