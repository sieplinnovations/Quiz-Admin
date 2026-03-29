import 'package:app_admin/utils/cached_image.dart';
import 'package:flutter/material.dart';
import 'package:line_icons/line_icons.dart';
import '../configs/config.dart';

class GetUserAvatar extends StatelessWidget {
  const GetUserAvatar({Key? key, this.imageUrl, this.assetString, this.cirlceSize}) : super(key: key);

  final String? imageUrl;
  final String? assetString;
  final double? cirlceSize;

  @override
  Widget build(BuildContext context) {
    return ClipOval(
      child: Container(
        height: cirlceSize ?? 30,
        width: cirlceSize ?? 30,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: Colors.grey.shade300,
        ),
        child: imageUrl != null
            ? CustomCacheImage(imageUrl: imageUrl ?? '', radius: cirlceSize ?? 30, errorIcon: LineIcons.user)
            : Image.asset(
                assetString ?? Config.defaultAvatarString,
                fit: BoxFit.cover,
                height: cirlceSize ?? 30,
                width: cirlceSize ?? 30,
              ),
      ),
    );
  }
}
