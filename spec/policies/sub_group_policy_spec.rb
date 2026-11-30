require 'rails_helper'

RSpec.describe SubGroupPolicy, type: :policy do
  subject { described_class.new(user, sub_group) }
  let(:member_actions) { [:index, :show, :join, :leave] }
  let(:leader_actions) { [:create, :new, :edit, :update, :destroy, :set_admin] }
  let(:management_actions) { [:manage_members, :add_member, :remove_member] }
  let(:all_action) { member_actions + leader_actions + management_actions }

  let(:sub_group) { create(:sub_group) }

  context 'when the user is the group leader' do
    let(:user) { sub_group.group.leader.user }

    it { is_expected.to permit_actions(all_action) }
  end

  context 'when the user is the group leader assistant' do
    let(:user) { sub_group.group.memberships.first(&:leader_assistant?).user }

    it { is_expected.to permit_actions(all_action) }
  end

  context 'when the user is a member' do
    let(:user) { create(:membership, group: sub_group.group).user }

    it { is_expected.to permit_actions(member_actions) }
    it { is_expected.to forbid_actions(leader_actions + management_actions) }
  end

  context 'when the user is an admin of the subgroup' do
    let(:user) { create(:sub_group_membership, sub_group: sub_group, admin: true).membership.user }

    it { is_expected.to permit_actions(member_actions + management_actions) }
    it { is_expected.to forbid_actions(leader_actions) }

    context 'when their group membership is inactive' do
      before { user.membership_for(sub_group.group).update!(end_date: Date.current) }

      it { is_expected.to forbid_actions(management_actions) }
    end

    context 'when their group membership is archived' do
      before { user.membership_for(sub_group.group).update!(archived: Date.current) }

      it { is_expected.to forbid_actions(management_actions) }
    end
  end

  context 'when the user is an admin of another subgroup in the same group' do
    let(:other_sub_group) { create(:sub_group, group: sub_group.group) }
    let(:user) { create(:sub_group_membership, sub_group: other_sub_group, admin: true).membership.user }

    it { is_expected.to permit_actions(member_actions) }
    it { is_expected.to forbid_actions(leader_actions + management_actions) }
  end

  context 'when the user is a regular subgroup member' do
    let(:user) { create(:sub_group_membership, sub_group: sub_group).membership.user }

    it { is_expected.to permit_actions(member_actions) }
    it { is_expected.to forbid_actions(leader_actions + management_actions) }
  end

  context 'when the user is an evaluation helper' do
    let(:user) { sub_group.group.memberships.find(&:evaluation_helper?).user }

    it { is_expected.to permit_actions(member_actions) }
    it { is_expected.to forbid_actions(leader_actions + management_actions) }
  end

  context 'when the user is not a group member' do
    let(:user) { create(:user) }

    it { is_expected.to forbid_actions(all_action) }
  end
end
