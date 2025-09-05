class GetListDevicesState {
  GetListDevicesState init() {
    return GetListDevicesState();
  }

  GetListDevicesState clone() {
    return GetListDevicesState();
  }
}

class SuccessGetData extends GetListDevicesState {
  List<dynamic>? listIpDevices;
  SuccessGetData({required this.listIpDevices});
}

class LoadingGetData extends GetListDevicesState {}

class ErrorGetData extends GetListDevicesState {}
