#include "script_component.hpp"

class CfgPatches {
    class rav_commander {
        name = "RAV HC AI - Commander";
        units[] = {};
        weapons[] = {};
        requiredVersion = 2.14;
        requiredAddons[] = {"rav_core", "rav_transport", "rav_logistics", "rav_fire_support", "rav_aviation"};
        author = "RAV HC AI Development";
        version = "3.6.0";
    };
};

class CfgFunctions {
    class rav {
        class commander {
            file = "\z\rav\addons\commander\functions";
            class registerObjective {};
            class registerSector {};
            class setCommanderDoctrine {};
            class updateStrategicPicture {};
            class applyStrategicDoctrine {};
            class unregisterObjective {};
            class assessForces {};
            class buildPlan {};
            class executePlan {};
            class getGroupKey {};
            class getObjectiveTaskPosition {};
            class selectTacticalPosition {};
            class evaluateApproachRoute {};
            class selectOverwatchPosition {};
            class assessAssignmentMovement {};
            class planRouteRecovery {};
            class applyTacticalPosture {};
            class clearObjectiveWaypoint {};
            class issueObjectiveWaypoint {};
            class processAssignments {};
            class coordinateObjectiveOperations {};
            class updateAttackMovementPhases {};
            class updateObjectiveOperations {};
            class releaseAssignment {};
            class registerCombatAsset {};
            class unregisterCombatAsset {};
            class requestCombatSupport {};
            class generateCombinedArmsRequests {};
            class getCombatSupportPosition {};
            class issueCombatSupportWaypoint {};
            class clearCombatSupportWaypoint {};
            class releaseCombatSupport {};
            class processCombatSupport {};
            class clearCombatSupportEngagement {};
            class analyzeCombatPlatform {};
            class selectCombatTurret {};
            class scoreCombatSupportTarget {};
            class evaluateCombatWeaponEnvelope {};
            class claimCombatTarget {};
            class assessCombatAssetReadiness {};
            class assessCombatSupportTarget {};
            class manageCombatAssets {};
            class getVehicleRecoveryProfile {};
            class registerVehicleRecoveryAsset {};
            class unregisterVehicleRecoveryAsset {};
            class processCombatAssetRecovery {};
            class replenishCombatAssetCrew {};
            class executeCombatSupport {};
            class runCommander {};
            class reportContact {};
            class scanContacts {};
            class classifyContact {};
            class fuseContacts {};
            class removeContact {};
            class pruneContacts {};
            class assessObjectives {};
            class makeTacticalDecisions {};
            class cloneCommanderValue {};
            class enterCommanderInstance {};
            class exitCommanderInstance {};
            class filterCommanderState {};
            class initCommanderInstances {};
            class isCommanderGlobalVariable {};
            class runAllCommanders {};
            class runCommanderInstance {};
            class withCommanderInstance {};
            class validateCommanderIsolation {};
        };
    };
};
