import 'package:bloc/bloc.dart';
import 'package:dio/dio.dart';
import 'package:iot_dr_torabi/utility/mdns_helper.dart';

import 'state.dart';

class GetListDevicesCubit extends Cubit<GetListDevicesState> {
  GetListDevicesCubit() : super(GetListDevicesState().init());
  final Dio _dio = Dio();

  void getIpAddress() async {
    emit(LoadingGetData());
    var listIps = await MdnsHelper.getMdnsServices();
    emit(SuccessGetData(listIpDevices: listIps));
  }
}
