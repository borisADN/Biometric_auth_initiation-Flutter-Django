from rest_framework import permissions, status
from rest_framework.response import Response
from rest_framework.views import APIView
from .serializers import RegisterSerializer
from rest_framework.views import APIView
from rest_framework.response import Response
from rest_framework import status, permissions
from rest_framework_simplejwt.tokens import RefreshToken
from .serializers import LoginSerializer
from django.db import transaction
from rest_framework_simplejwt.token_blacklist.models import OutstandingToken, BlacklistedToken

from rest_framework import serializers

class LoginView(APIView):
    permission_classes = [permissions.AllowAny]

    def post(self, request):
        serializer = LoginSerializer(data=request.data)
        serializer.is_valid(raise_exception=True)
        user = serializer.validated_data['user']

        refresh = RefreshToken.for_user(user)
        access_token = str(refresh.access_token)
        refresh_token = str(refresh)

        return Response({
            'access_token': access_token,
            'refresh_token': refresh_token,
            'expires_in': int(refresh.access_token.lifetime.total_seconds()),
            'user': {
                'id': user.pk,
                'email': user.email
            }
        }, status=status.HTTP_200_OK)
    

class RegisterView(APIView):
    permission_classes = [permissions.AllowAny]  # tu peux limiter plus tard

    def post(self, request):
        serializer = RegisterSerializer(data=request.data)
        serializer.is_valid(raise_exception=True)
        user = serializer.save()
        return Response({
            'id': user.pk,
            'email': user.email
        }, status=status.HTTP_201_CREATED)


class ChangePasswordSerializer(serializers.Serializer):
    old_password = serializers.CharField(write_only=True)
    new_password = serializers.CharField(write_only=True)

class ChangePasswordView(APIView):
    permission_classes = [permissions.IsAuthenticated]

    def post(self, request):
        serializer = ChangePasswordSerializer(data=request.data)
        serializer.is_valid(raise_exception=True)

        user = request.user
        old = serializer.validated_data['old_password']
        new = serializer.validated_data['new_password']

        if not user.check_password(old):
            return Response({'detail': 'Ancien mot de passe incorrect'}, status=status.HTTP_400_BAD_REQUEST)

        with transaction.atomic():
            user.set_password(new)
            user.save()

            # Révoque tous les refresh tokens existants (déconnexion sur tous les appareils)
            outstanding = OutstandingToken.objects.filter(user=user)
            for ot in outstanding:
                try:
                    BlacklistedToken.objects.get_or_create(token=ot)
                except:
                    pass

        return Response({'detail': 'Mot de passe modifié. Veuillez vous reconnecter.'}, status=status.HTTP_200_OK)
