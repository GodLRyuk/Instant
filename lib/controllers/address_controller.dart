import 'package:get/get.dart';
import 'package:instant_delivery/services/api_service.dart';
import 'package:instant_delivery/services/log_service.dart';
import '../models/address_model.dart';

class AddressController extends GetxController {
  var addressList = <AddressModel>[].obs;
  var selectedAddress = Rxn<AddressModel>();
  var isLoading = false.obs;
  final isSaving = false.obs;

  final ApiService _apiService = ApiService();

  /// 🔥 FETCH ADDRESSES
  Future<void> fetchAddresses() async {
    try {
      isLoading.value = true;

      final data = await _apiService.getAddresses();

      addressList.value = data;

      /// auto-select default address
      if (data.isNotEmpty) {
        selectedAddress.value = data.firstWhere(
          (a) => a.isDefault,
          orElse: () => data.first,
        );
      }
    } catch (e) {
      LogService.e("Address fetch error", error: e);
    } finally {
      isLoading.value = false;
    }
  }

  Future<bool> addNewAddress({
    required String fullAddress,
    required String city,
    required String state,
    required String pincode,
    required String nearestLandmark,
    required String name,
    required String phone,
  }) async {
    if (isSaving.value) return false;
    isSaving.value = true;
    try {
      await _apiService.addAddress(
        fullAddress: fullAddress,
        name: name,
        phone: phone,
        city: city,
        state: state,
        pincode: pincode,
        nearestLandmark: nearestLandmark,
      );

      await fetchAddresses();
      return true;
    } catch (e) {
      LogService.e('Address save error', error: e);
      return false;
    } finally {
      isSaving.value = false;
    }
  }

  /// 🔥 SELECT ADDRESS
  void selectAddress(AddressModel address) {
    selectedAddress.value = address;
  }
}
