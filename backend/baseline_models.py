"""Baseline schema matching 0001_accounts for safe adoption verification."""
from sqlalchemy import (JSON, BigInteger, ForeignKey, Integer, String,
                        UniqueConstraint)
from sqlalchemy.orm import DeclarativeBase, Mapped, mapped_column


class BaselineBase(DeclarativeBase):
    pass


class BaselineUser(BaselineBase):
    __tablename__ = 'users'
    id: Mapped[str] = mapped_column(String(36), primary_key=True)


class BaselineIdentity(BaselineBase):
    __tablename__ = 'auth_identities'
    __table_args__ = (UniqueConstraint('provider', 'subject'),)
    id: Mapped[str] = mapped_column(String(36), primary_key=True)
    user_id: Mapped[str] = mapped_column(ForeignKey('users.id', ondelete='CASCADE'))
    provider: Mapped[str] = mapped_column(String(16))
    subject: Mapped[str] = mapped_column(String(255))


class BaselineProfile(BaselineBase):
    __tablename__ = 'profiles'
    user_id: Mapped[str] = mapped_column(ForeignKey('users.id', ondelete='CASCADE'), primary_key=True)
    nickname: Mapped[str | None] = mapped_column(String(24), unique=True, nullable=True)
    avatar: Mapped[str | None] = mapped_column(String(2048), nullable=True)


class BaselineCVData(BaselineBase):
    __tablename__ = 'cv_data'
    user_id: Mapped[str] = mapped_column(ForeignKey('users.id', ondelete='CASCADE'), primary_key=True)
    data: Mapped[dict] = mapped_column(JSON)


class BaselineLearning(BaselineBase):
    __tablename__ = 'learning_progress'
    user_id: Mapped[str] = mapped_column(ForeignKey('users.id', ondelete='CASCADE'), primary_key=True)
    data: Mapped[dict] = mapped_column(JSON)


class BaselineTestResults(BaselineBase):
    __tablename__ = 'test_results'
    user_id: Mapped[str] = mapped_column(ForeignKey('users.id', ondelete='CASCADE'), primary_key=True)
    data: Mapped[dict] = mapped_column(JSON)


class BaselineSyncRecord(BaselineBase):
    __tablename__ = 'sync_records'
    user_id: Mapped[str] = mapped_column(ForeignKey('users.id', ondelete='CASCADE'), primary_key=True)
    revision: Mapped[int] = mapped_column(Integer, default=0)
    snapshot: Mapped[dict | None] = mapped_column(JSON, nullable=True)
    mutation_id: Mapped[str | None] = mapped_column(String(64), nullable=True)
    digest: Mapped[str | None] = mapped_column(String(64), nullable=True)


class BaselineUserSession(BaselineBase):
    __tablename__ = 'user_sessions'
    token_hash: Mapped[str] = mapped_column(String(64), primary_key=True)
    user_id: Mapped[str] = mapped_column(ForeignKey('users.id', ondelete='CASCADE'))
    expires: Mapped[int] = mapped_column(BigInteger)

